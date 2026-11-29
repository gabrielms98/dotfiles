#!/usr/bin/env bash

rex split -b "$REX_BLOCK" --split=right --ratio 30 -c "$PWD" -- cursor-agent
