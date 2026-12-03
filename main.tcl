# main.tcl: starts the CLI or the GUI. Item 2 of docs/dev/spec.md completes it.
# SPDX-License-Identifier: MIT
puts {usage: cardbox [--data DIR] COMMAND [ARG...]}
puts {       cardbox add --player NAME --set SET --number N [--team T] [--year Y]}
puts {                   [--grade G] [--value V] [--want]}
puts {       cardbox list [--set SET] [--sort KEY] [--json]}
puts {       cardbox find QUERY [--sort KEY] [--json]}
puts {       cardbox --help | -h | --version}