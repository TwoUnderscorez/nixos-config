#!/bin/sh
pushed=1
while [ $pushed -ne 0 ]; do
  attic push hexnas-public $1
  pushed=$?
done
