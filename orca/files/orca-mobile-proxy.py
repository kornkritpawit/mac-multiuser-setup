"""Expose only this user's SSH-managed Orca websocket on a fixed VPN port.

Usage: orca-mobile-proxy.py VPN_IP PORT

Orca hands out loopback ports in start order, so they can swap between users
when several Remotes restart together. Phones keep the fixed PORT; the current
loopback port is looked up again for every connection.
"""
import asyncio
import json
import os
import sys
from pathlib import Path
from urllib.parse import urlsplit

ADDRESS, PORT = sys.argv[1], int(sys.argv[2])
RECORD = Path.home() / ".orca/orca-runtime.json"
problem = None


def report(message):
    """Log a problem once until it changes; retries would fill the log."""
    global problem
    if message != problem:
        problem = message
        print(message, flush=True)


def target():
    record = json.loads(RECORD.read_text())
    pid = record["pid"]
    if not isinstance(pid, int) or pid <= 1:
        raise ValueError("Invalid Orca process")
    # Sends nothing; OSError if it is gone or belongs to another user. A stale
    # record could point at a port another user's Orca now owns.
    os.kill(pid, 0)
    for item in record["transports"]:
        if item["kind"] == "websocket":
            url = urlsplit(item["endpoint"])
            if url.hostname == "127.0.0.1" and url.port and url.port >= 1024:
                return url.port
    raise ValueError("No local Orca websocket")


async def pipe(reader, writer):
    while data := await reader.read(65536):
        writer.write(data)
        await writer.drain()


async def handle(reader, writer):
    global problem
    upstream = None
    try:
        remote, upstream = await asyncio.open_connection("127.0.0.1", target())
        problem = None
        # Either side closing ends the websocket, so stop both directions.
        tasks = [asyncio.create_task(pipe(reader, upstream)),
                 asyncio.create_task(pipe(remote, writer))]
        await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
        for task in tasks:
            task.cancel()
        await asyncio.gather(*tasks, return_exceptions=True)
    except (OSError, ValueError, KeyError) as exc:
        report(f"No SSH runtime for this connection: {exc}")
    finally:
        writer.close()
        if upstream:
            upstream.close()


async def main():
    while True:
        try:
            server = await asyncio.start_server(handle, ADDRESS, PORT)
            break
        except OSError as exc:
            report(f"Waiting for {ADDRESS}:{PORT}: {exc}")
            await asyncio.sleep(10)
    async with server:
        print(f"Listening on {ADDRESS}:{PORT}", flush=True)
        await server.serve_forever()


asyncio.run(main())
