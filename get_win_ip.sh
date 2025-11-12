#!/usr/bin/env bash
awk '/^nameserver/ {print $2; exit}' /etc/resolv.conf
