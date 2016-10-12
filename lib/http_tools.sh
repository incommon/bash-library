#!/bin/bash

#######################################################################
# Copyright 2013--2016 Tom Scavo
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#######################################################################

# has this file already been sourced?
if [ "$(type -t get_response_code)" = function ]; then 
	return 0 
fi

#######################################################################
#
# This function takes a file containing an HTTP response header and  
# returns the HTTP response code.
#
# Usage: get_response_code FILE
#
# This function requires the following library files:
#
# command_paths.sh
#
# These library files must be sourced BEFORE calling this function.
#
#######################################################################

get_response_code () {

	if ! $COMMAND_PATHS; then
		echo "ERROR: global command paths not found" >&2
		return 2
	fi
	
	# check the number of arguments
	if [ $# -ne 1 ]; then
		echo "ERROR: incorrect number of arguments: $# (1 required)" >&2
		return 2
	fi
	
	# make sure the file exists
	if [ ! -f "$1" ]; then
		echo "ERROR: file does not exist: $1" >&2
		return 2
	fi
	
	# extract the response code from the header
	/bin/cat "$1" \
		| /usr/bin/head -1 \
		| $_SED -e 's/^[^ ]* \([^ ]*\) .*$/\1/'
		
	return 0
}

#######################################################################
#
# This function takes a file containing an HTTP response header and
# a header name, and then returns the header value (if any).
#
# Usage: get_header_value FILE HEADER_NAME
#
# This function requires the following library files:
#
# command_paths.sh
#
# These library files must be sourced BEFORE calling this function.
#
#######################################################################

get_header_value () {

	if ! $COMMAND_PATHS; then
		echo "ERROR: global command paths not found" >&2
		return 2
	fi
	
	# check the number of arguments
	if [ $# -ne 2 ]; then
		echo "ERROR: incorrect number of arguments: $# (2 required)" >&2
		return 2
	fi
	
	# make sure the file exists
	if [ ! -f "$1" ]; then
		echo "ERROR: file does not exist: $1" >&2
		return 2
	fi
	
	# extract the desired value from the header
#	/bin/cat "$1" \
#		| $_GREP -F "$2" \
#		| /usr/bin/tr -d "\r" \
#		| $_SED -e 's/^[^:]*: [ ]*//' -e 's/[ ]*$//'
	/bin/cat "$1" \
		| $_GREP "^$2:" \
		| $_SEDEXT -e 's/^[^:]+:[[:space:]]+//' \
		| $_SEDEXT -e 's/[[:space:]]*$//'
		
	return 0
}

# URL encoder/decoder
# see: https://gist.github.com/cdown/1163649
url_encode () {
	local c
	local l=${#1}
	
	for (( i = 0 ; i < l ; i++ )); do
		c=${1:i:1}
		case "$c" in
			[a-zA-Z0-9.~_-]) printf "$c" ;;
			' ') printf + ;;
			*) printf '%%%X' "'$c"
		esac
	done
	
	return 0
}
url_decode () {
	local data=${1//+/ }
	printf '%b' "${data//%/\x}"
}

