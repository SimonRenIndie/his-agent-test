#!/bin/sh
# Prints a greeting: greet.sh <name> → "Hello, <name>!". With no name, or a name of only spaces: "Hello, world!".
name=$1
case $name in *[!\ ]*) ;; *) name=world ;; esac
echo "Hello, $name!"
