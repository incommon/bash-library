#!/bin/bash

#######################################################################
# Copyright 2016--2017 Internet2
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

#######################################################################
# Help message
#######################################################################

display_help () {
/bin/cat <<- HELP_MSG
	This script retrieves and caches HTTP resources on disk. 
	A previously cached resource is retrieved via HTTP Conditional 
	GET [RFC 7232]. If the web server responds with HTTP 200 OK,
	the new resource is cached and written to stdout. If the web 
	server responds with 304 Not Modified, the cached resource 
	is output instead.
	
	Usage: ${0##*/} [-hvq] [-F | -C] URL
	
	This script takes a single command-line argument. The URL 
	argument is the absolute URL of an HTTP resource. The script 
	requests the resource at the given URL using the curl 
	command-line tool.
	
	This script requires two environment variables. CACHE_DIR is
	the absolute path to the cache directory (which may or may not
	exist) whereas LIB_DIR specifies a directory containing various 
	helper scripts.

	Options:
	   -h      Display this help message
	   -v      Log verbose messages
	   -q      Log no messages
	   -F      Enables "Force Output Mode"
	   -C      Enables "Cache Only Mode"

	Option -h is mutually exclusive of all other options.
	
	The default behavior of the script is modified by using 
	option -F or -C, which are mutually exclusive. Force Output 
	Mode (option -F) forces the return of a fresh resource. The 
	resource is output on stdout if and only if the server 
	responds with 200. If the response is 304, the script silently
	fails with exit code 1.
	 
	Cache Only Mode (option -C) bypasses the GET request altogether 
	and goes directly to cache. If the resource resides in cache, 
	it is output on stdout, otherwise the script silently fails
	with exit code 1.
	
	LIBRARY
	
	Environment variable LIB_DIR specifies a directory containing at
	least the following library files, which act as helper scripts for 
	${0##*/}:

	$LIB_FILENAMES

	EXAMPLES
	
	  url=http://md.incommon.org/InCommon/InCommon-metadata.xml
	  ${0##*/} \$url      # Retrieve the resource using HTTP conditional GET
	  ${0##*/} -F \$url   # Enable Force Output Mode
	  ${0##*/} -C \$url   # Enable Cache Only Mode
HELP_MSG
}

#######################################################################
# Bootstrap
#######################################################################

script_name=${0##*/}  # equivalent to basename $0

# determine the source lib directory
if [ -z "$LIB_DIR" ]; then
	echo "ERROR: $script_name requires env var LIB_DIR" >&2
	exit 2
fi
if [ ! -d "$LIB_DIR" ]; then
	echo "ERROR: $script_name: directory does not exist: $LIB_DIR" >&2
	exit 2
fi

# library filenames (always list core_lib first)
LIB_FILENAMES="core_lib.sh
http_tools.sh"

# source lib files
for lib_filename in $LIB_FILENAMES; do
	lib_file="$LIB_DIR/$lib_filename"
	if [ ! -f "$lib_file" ]; then
		echo "ERROR: $script_name: lib file does not exist: $lib_file" >&2
		exit 2
	fi
	source "$lib_file"
	status_code=$?
	if [ $status_code -ne 0 ]; then
		echo "ERROR: $script_name failed to source lib file ($status_code) $lib_file" >&2
		exit 2
	fi
done

# If env var TMPDIR exists, use it; otherwise 
# create a new TMPDIR and use that instead.
if [ -z "$TMPDIR" ] || [ ! -d "$TMPDIR" ]; then
	# create temporary directory
	TMPDIR="$( make_temp_file -d )"
	if [ ! -d "$TMPDIR" ] ; then
		printf "ERROR: $script_name unable to create temporary dir\n" >&2
		exit 2
	fi
fi

# use TMPDIR directory (remove trailing slash)
tmp_dir="${TMPDIR%%/}/${script_name%%.*}_$$"

# every run of this script gets its own subdir
if [ -d "$tmp_dir" ]; then
	echo "ERROR: $script_name: directory already exists: $tmp_dir" >&2
	exit 2
fi

# determine the cache directory
if [ -z "$CACHE_DIR" ]; then
	echo "ERROR: $script_name requires env var CACHE_DIR" >&2
	exit 2
fi
if [ ! -d "$CACHE_DIR" ]; then
	/bin/mkdir "$CACHE_DIR"
	status_code=$?
	if [ $status_code -ne 0 ]; then
		echo "ERROR: $script_name failed to create dir $CACHE_DIR ($status_code)" >&2
		exit 2
	fi
fi

#######################################################################
# Process command-line options and arguments
#######################################################################

help_mode=false; verbose_mode=false; quiet_mode=false; local_opts=
while getopts ":hvqFC" opt; do
	case $opt in
		h)
			help_mode=true
			;;
		v)
			verbose_mode=true
			quiet_mode=false
			local_opts="$local_opts -$opt"
			;;
		q)
			verbose_mode=false
			quiet_mode=true
			;;
		F)
			local_opts="$local_opts -$opt"
			;;
		C)
			local_opts="$local_opts -$opt"
			;;
		\?)
			echo "ERROR: $script_name: Unrecognized option: -$OPTARG" >&2
			exit 2
			;;
		:)
			echo "ERROR: $script_name: Option -$OPTARG requires an argument" >&2
			exit 2
			;;
	esac
done

if $help_mode; then
	display_help
	exit 0
fi

# determine the location of the web resource
shift $(( OPTIND - 1 ))
if [ $# -ne 1 ]; then
	echo "ERROR: $script_name: wrong number of arguments: $# (1 required)" >&2
	exit 2
fi
location="$1"

#######################################################################
# Initialization
#######################################################################

# determine the log file
if $quiet_mode; then
	log_file=/dev/null
else
	log_file="$CACHE_DIR/cget_log.txt"
	local_opts="$local_opts -L $log_file"
fi

# create temporary subdirectory
/bin/mkdir "$tmp_dir"
status_code=$?
if [ $status_code -ne 0 ]; then
	echo "ERROR: $script_name failed to create tmp dir ($status_code) $tmp_dir" >&2
	exit 2
fi
$verbose_mode && print_log_message -D "$script_name creating temp dir: $tmp_dir" "$log_file"

# temporary file
tmp_file="${tmp_dir}/http_resource_$$"

#######################################################################
# Main processing
#######################################################################

# Functions print_log_message and clean_up_and_exit defined in core_lib.sh
# Function conditional_get defined in http_tools.sh

print_log_message "$script_name requesting resource: $location" "$log_file"

# get the resource
conditional_get $local_opts -d "$CACHE_DIR" -T "$tmp_dir" "$location" > "$tmp_file"
status_code=$?
if [ $status_code -ne 0 ]; then
	if [ $status_code -gt 1 ]; then
		echo "ERROR: $script_name failed to get resource ($status_code): $location" >&2
	fi
	clean_up_and_exit -d "$tmp_dir" $status_code
fi

# output the resource
/bin/cat "$tmp_file"
status_code=$?
if [ $status_code -ne 0 ]; then
	echo "ERROR: $script_name unable to cat output ($status_code)" >&2
	clean_up_and_exit -d "$tmp_dir" 3
fi

exit 0
