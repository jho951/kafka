#!/usr/bin/env python3
"""Kafka metadata의 advertised endpoint와 실제 TCP 접근 확인."""

import argparse
import socket
import struct


def read_exact(connection, size):
    chunks = bytearray()
    while len(chunks) < size:
        chunk = connection.recv(size - len(chunks))
        if not chunk:
            raise RuntimeError("Kafka 응답이 중간에 종료되었습니다.")
        chunks.extend(chunk)
    return bytes(chunks)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("host", nargs="?", default="localhost")
    parser.add_argument("port", nargs="?", type=int, default=9092)
    args = parser.parse_args()
    client_id = b"kafka-service-check"
    request = struct.pack(">hhih", 3, 0, 1, len(client_id)) + client_id + struct.pack(">i", 0)
    with socket.create_connection((args.host, args.port), timeout=10) as connection:
        connection.sendall(struct.pack(">i", len(request)) + request)
        size = struct.unpack(">i", read_exact(connection, 4))[0]
        if not 8 <= size <= 16 * 1024 * 1024:
            raise RuntimeError("유효하지 않은 Kafka metadata 응답 크기입니다.")
        response = read_exact(connection, size)
    correlation_id, broker_count = struct.unpack_from(">ii", response)
    if correlation_id != 1 or broker_count < 1:
        raise RuntimeError("Kafka metadata에서 broker를 찾지 못했습니다.")
    offset = 8
    for _ in range(broker_count):
        broker_id, host_length = struct.unpack_from(">ih", response, offset)
        offset += 6
        if host_length < 1:
            raise RuntimeError("유효하지 않은 advertised hostname입니다.")
        host = response[offset:offset + host_length].decode()
        offset += host_length
        port = struct.unpack_from(">i", response, offset)[0]
        offset += 4
        with socket.create_connection((host, port), timeout=10):
            pass
        print(f"broker={broker_id} advertised={host}:{port} 접근 확인")


if __name__ == "__main__":
    main()
