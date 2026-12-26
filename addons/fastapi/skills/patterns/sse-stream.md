# SSE — Streaming events to the browser

A FastAPI Server-Sent Events route: LLM tokens, job progress, live events. The
route stays one line, the service yields the frames. A chat over documents uses
the same envelope with more event types: `patterns/rag-chat.md`, when the project
has it.

## Endpoint

```python
@router.post("/{project_id}/stream")
async def stream_chat(
    project_id: str,
    data: ChatRequest,
    db: AsyncSession = Depends(get_db),
    current_user: User = Depends(get_current_user),
) -> StreamingResponse:
    return StreamingResponse(
        chat_service.stream(db, current_user.tenant_id, project_id, data),
        media_type="text/event-stream",
        headers={
            "Cache-Control": "no-cache",
            "Connection": "keep-alive",
            "X-Accel-Buffering": "no",
        },
    )
```

## Service

```python
async def stream(...) -> AsyncGenerator[str, None]:
    try:
        ...
        async for token in self._stream_llm(prompt):
            answer += token
            yield f"data: {json.dumps({'type': 'token', 'content': token})}\n\n"

        yield f"data: {json.dumps({'type': 'sources', 'content': sources})}\n\n"
        await self._persist(...)          # after the stream, not during
    except Exception:
        logger.exception("Stream failed")
        yield f"data: {json.dumps({'type': 'error', 'content': '<user message>'})}\n\n"

    # Terminal event on both paths — and NOT in a `finally`. See below.
    yield f"data: {json.dumps({'type': 'done'})}\n\n"
```

Every event is `{"type": …}`, one envelope for the whole API, declared once and
shared with the frontend:

| `type`    | Payload key | When                                   |
| --------- | ----------- | -------------------------------------- |
| `token`   | `content`   | during generation                      |
| `sources` | `content`   | after the text                         |
| `error`   | `content`   | where the stream failed                |
| `done`    | —           | always last, on both normal paths      |

`except Exception` does not catch a disconnect (`CancelledError`,
`GeneratorExit`): it passes through, and no frame is owed to anyone.

### Never `yield` from a `finally`

It is the obvious way to guarantee the terminator, and it breaks the one case it
was written for. When the client hangs up, the generator can be closed with
`GeneratorExit` raised at its suspended `yield`; the `finally` runs, and a
`yield` there gets you

```
RuntimeError: async generator ignored GeneratorExit
```

— an exception in the server logs, for a frame nobody is listening to any more.
Put the terminator on both normal paths instead, as above. A `finally` is still
the right place for **cleanup that neither yields nor awaits**: a plain
`side_task.cancel()`. An `await` there is cancelled again on a disconnect.

## Progress variant

```python
try:
    for i, step in enumerate(STEPS):
        pct = i / len(STEPS) * 100
        yield f"data: {json.dumps({'type': 'progress', 'step': step, 'pct': pct})}\n\n"
        await run_step(step, ...)
except Exception:
    logger.exception("Job failed")
    yield f"data: {json.dumps({'type': 'error', 'content': '<user message>'})}\n\n"
yield f"data: {json.dumps({'type': 'done'})}\n\n"
```

`done` means "nothing more will come", not "it worked": the client shows a success only
if no `error` came before it.

## Rules

- `media_type="text/event-stream"`, and the three anti-buffering headers —
  without `X-Accel-Buffering: no`, nginx holds the tokens and delivers the whole
  answer at once
- Wire format `data: {json}\n\n` — the double newline is the frame delimiter
- Return type `AsyncGenerator[str, None]`
- **A terminal event on every path**, error included: a client waiting for a
  terminator it never receives spins forever — emitted from the normal paths,
  never from a `finally` (see above)
- Once the first byte is sent the status is 200 — an exception can no longer
  become a 4xx/5xx. Catch it and emit an `error` event
- Persist after the stream completes, never per token
- Parallel side work: `asyncio.create_task` **before** the stream loop, awaited
  after — sequentially the user pays for both — and cancelled in a `finally`
- Never share the request `AsyncSession` across concurrent tasks: it is not
  concurrency-safe, and it fails under load, not in dev
- Isolation filtering happens in the service, not in the route
- No `Any`
- A stream through `BaseHTTPMiddleware` can break: `patterns/middleware.md`

## Checklist

- [ ] `StreamingResponse` + `text/event-stream` + anti-buffering headers
- [ ] Generator typed `AsyncGenerator[str, None]`
- [ ] `data: {"type": …}\n\n` frames, documented for the frontend
- [ ] Terminal event on success **and** on error, and no `yield` in a `finally`
- [ ] Errors caught inside the generator
- [ ] Persistence after completion
- [ ] Auth dependency on the route
- [ ] A test that collects the event sequence, and one `curl -N` by hand
