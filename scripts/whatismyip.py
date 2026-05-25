#!/usr/bin/env python3

from __future__ import annotations

import ipaddress
import json
import re
import socket
import subprocess
import sys
import urllib.request
from dataclasses import dataclass
from typing import Optional


PUBLIC_IPV4_ENDPOINTS: tuple[str, ...] = (
	"https://api.ipify.org",
	"https://ifconfig.co/ip",
	"https://ipv4.icanhazip.com",
)


@dataclass(frozen=True)
class OutboundIPv4:
	src: Optional[str] = None
	dev: Optional[str] = None
	via: Optional[str] = None
	cidr: Optional[str] = None


def _validate_ipv4(text: str) -> Optional[str]:
	candidate = text.strip()
	try:
		return str(ipaddress.IPv4Address(candidate))
	except Exception:
		return None


def get_public_ipv4(timeout_s: float = 3.0) -> Optional[str]:
	headers = {
		"User-Agent": "whatismyip/1.0 (+https://local)"
	}
	for url in PUBLIC_IPV4_ENDPOINTS:
		try:
			req = urllib.request.Request(url, headers=headers)
			with urllib.request.urlopen(req, timeout=timeout_s) as resp:
				body = resp.read().decode("utf-8", errors="replace")
			ip = _validate_ipv4(body)
			if ip:
				return ip
		except Exception:
			continue
	return None


def _run_ip_cmd(args: list[str]) -> Optional[str]:
	try:
		out = subprocess.check_output(args, stderr=subprocess.DEVNULL, text=True)
		return out.strip()
	except Exception:
		return None


def _parse_ip_route_get(output: str) -> OutboundIPv4:
	# Example:
	# 1.1.1.1 via 192.168.1.1 dev wlp2s0 src 192.168.1.50 uid 1000
	tokens = output.split()
	dev = None
	src = None
	via = None
	for i, tok in enumerate(tokens):
		if tok == "dev" and i + 1 < len(tokens):
			dev = tokens[i + 1]
		elif tok == "src" and i + 1 < len(tokens):
			src = tokens[i + 1]
		elif tok == "via" and i + 1 < len(tokens):
			via = tokens[i + 1]
	return OutboundIPv4(src=_validate_ipv4(src or "") if src else None, dev=dev, via=_validate_ipv4(via or "") if via else None)


def _get_outbound_src_ipv4_via_socket() -> Optional[str]:
	# UDP connect doesn't send packets; it just lets the kernel choose a source IP.
	try:
		with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
			s.connect(("8.8.8.8", 80))
			return _validate_ipv4(s.getsockname()[0])
	except Exception:
		return None


def _get_cidr_for_src_on_dev(src: str, dev: str) -> Optional[str]:
	raw = _run_ip_cmd(["ip", "-j", "addr", "show", "dev", dev])
	if not raw:
		return None
	try:
		data = json.loads(raw)
	except Exception:
		return None

	# ip -j addr show dev <dev> returns a list with 0/1 items.
	if not isinstance(data, list) or not data:
		return None
	item = data[0]
	addr_info = item.get("addr_info")
	if not isinstance(addr_info, list):
		return None

	for addr in addr_info:
		if not isinstance(addr, dict):
			continue
		if addr.get("family") != "inet":
			continue
		local = addr.get("local")
		if local != src:
			continue
		prefixlen = addr.get("prefixlen")
		if not isinstance(prefixlen, int):
			continue
		network = ipaddress.IPv4Network(f"{src}/{prefixlen}", strict=False)
		return str(network)
	return None


def get_outbound_ipv4() -> OutboundIPv4:
	route = _run_ip_cmd(["ip", "route", "get", "1.1.1.1"])
	info = OutboundIPv4()
	if route:
		info = _parse_ip_route_get(route)

	src = info.src or _get_outbound_src_ipv4_via_socket()
	dev = info.dev
	via = info.via
	cidr = None
	if src and dev:
		cidr = _get_cidr_for_src_on_dev(src, dev)
	return OutboundIPv4(src=src, dev=dev, via=via, cidr=cidr)


def main() -> int:
	public_ip = get_public_ipv4()
	outbound = get_outbound_ipv4()

	print(f"Public IPv4 : {public_ip or 'N/A'}")

	src = outbound.src or "N/A"
	extras: list[str] = []
	if outbound.dev:
		extras.append(f"dev {outbound.dev}")
	if outbound.cidr:
		extras.append(f"cidr {outbound.cidr}")
	if outbound.via:
		extras.append(f"gw {outbound.via}")
	if extras:
		print(f"Local IPv4  : {src} ({', '.join(extras)})")
	else:
		print(f"Local IPv4  : {src}")

	return 0


if __name__ == "__main__":
	raise SystemExit(main())
