#!/usr/bin/env bash
# Starts the development servers after selecting this project's Ruby and Node.
# RVM reads unset variables while loading, so this script leaves nounset off.
set -eo pipefail

cd "$(dirname "$0")"

source /usr/share/rvm/scripts/rvm
rvm use "$(cat .ruby-version)"

source ~/.nvm/nvm.sh
nvm use

exec bin/dev "$@"
