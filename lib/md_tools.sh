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
# Get entity metadata from a local file.
#
# Usage: getEntityFromFile -f MD_PATH ID
#
# A return code > 1 is a serious error worthy of early termination
#######################################################################
getEntityFromFile () {

	if [ "$COMMAND_PATHS" != true ]; then
		echo "ERROR: $FUNCNAME: global command paths not found" >&2
		return 2
	fi
	
	local md_path
	local entityID
	local entityDescriptor
	
	local opt
	local OPTARG
	local OPTIND
	while getopts ":f:" opt; do
		case $opt in
			f)
				md_path="$OPTARG"
				;;
			\?)
				echo "ERROR: $FUNCNAME: Unrecognized option: -$OPTARG" >&2
				return 2
				;;
			:)
				echo "ERROR: $FUNCNAME: Option -$OPTARG requires an argument" >&2
				return 2
				;;
		esac
	done

	# a metadata file is REQUIRED
	if [ -z "$md_path" ]; then
		echo "ERROR: $FUNCNAME: MD_PATH (option -f) does not exist" >&2
		return 2
	fi
	if [ ! -f "$md_path" ]; then
		echo "ERROR: $FUNCNAME: file does not exist: $md_path" >&2
		return 2
	fi

	# make sure there is one (and only one) command-line argument
	shift $(( OPTIND - 1 ))
	if [ $# -ne 1 ]; then
		echo "ERROR: $FUNCNAME: incorrect number of arguments: $# (1 required)" >&2
		return 2
	fi
	entityID=$1

	# get the entity descriptor from the metadata file using sed
	#entityDescriptor=$( /bin/cat $md_path \
	#	| $_SED -n -e '\;<\(md:\)\{0,1\}EntityDescriptor.* entityID="'${entityID}'";,\;EntityDescriptor>;p'
	#)

	# determine the source lib directory
	if [ -z "$LIB_DIR" ]; then
		echo "ERROR: $FUNCNAME requires env var LIB_DIR" >&2
		return 2
	fi
	if [ ! -d "$LIB_DIR" ]; then
		echo "ERROR: $FUNCNAME: directory does not exist: $LIB_DIR" >&2
		return 2
	fi
	if [ ! -f "$LIB_DIR/extract_entity.xsl" ]; then
		echo "ERROR: $FUNCNAME: stylesheet does not exist: $LIB_DIR/extract_entity.xsl" >&2
		return 2
	fi
	
	# get the entity descriptor from the metadata file using parameterized xslt
	entityDescriptor=$( /bin/cat $md_path \
		| /usr/bin/xsltproc --stringparam entityID $entityID $LIB_DIR/extract_entity.xsl -
	)
	
	if [ -z "$entityDescriptor" ]; then
		echo "ERROR: $FUNCNAME: no entity descriptor for entityID: $entityID" >&2
		return 1
	fi

	echo "$entityDescriptor"
}

#######################################################################
# Get entity metadata from a Metadata Query Server.
#
# Usage: getEntityFromServer -T TMP_DIR -u MDQ_BASE_URL ID
#
# A temporary file containing the HTTP response is created in TMP_DIR.
#
# A return code > 1 is a serious error worthy of early termination
#######################################################################
getEntityFromServer () {

	if [ "$COMMAND_PATHS" != true ]; then
		echo "ERROR: $FUNCNAME: global command paths not found" >&2
		return 2
	fi
	
	# external dependency
	if [ "$(type -t percent_encode)" != function ]; then
		echo "ERROR: $FUNCNAME: function percent_encode not found" >&2
		return 2
	fi

	local tmp_dir
	local mdq_base_url
	local tmp_response_file
	local entityID
	local encoded_id
	local return_status
	local mdq_request_url
	local output
	local exit_code
	local response_code

	local opt
	local OPTARG
	local OPTIND
	while getopts ":T:u:" opt; do
		case $opt in
			T)
				tmp_dir="$OPTARG"
				;;
			u)
				mdq_base_url="$OPTARG"
				;;
			\?)
				echo "ERROR: $FUNCNAME: Unrecognized option: -$OPTARG" >&2
				return 2
				;;
			:)
				echo "ERROR: $FUNCNAME: Option -$OPTARG requires an argument" >&2
				return 2
				;;
		esac
	done

	if [ -z "$mdq_base_url" ]; then
		echo "ERROR: $FUNCNAME: MDQ_BASE_URL (option -u) does not exist" >&2
		return 2
	fi

	if [ -z "$tmp_dir" ]; then
		echo "ERROR: $FUNCNAME: TMP_DIR (option -d) does not exist" >&2
		return 2
	fi
	if [ ! -d "$tmp_dir" ]; then
		echo "ERROR: $FUNCNAME: temp directory does not exist: $tmp_dir" >&2
		return 2
	fi
	tmp_response_file="$tmp_dir/mdq_response.txt"
	tmp_log_file="$tmp_dir/mdq_log.txt"
	
	# make sure there is one (and only one) command-line argument
	shift $(( OPTIND - 1 ))
	if [ $# -ne 1 ]; then
		echo "ERROR: $FUNCNAME: incorrect number of arguments: $# (1 required)" >&2
		return 2
	fi
	entityID=$1

	# percent-encode the identifier
	encoded_id=$( percent_encode $entityID )
	return_status=$?
	if [ "$return_status" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: failed to percent-encode the entityID: $entityID" >&2
		return 3
	fi

	# compute the MDQ protocol request URL
	mdq_request_url=$( construct_mdq_url $mdq_base_url $encoded_id )
	return_status=$?
	if [ "$return_status" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: failed to construct the request URL from the encoded entityID: $encoded_id" >&2
		return 3
	fi

	# get a single entity descriptor via the MDQ protocol
	output=$( /usr/bin/curl --silent \
		--output "$tmp_response_file" \
		--write-out 'response:%{http_code};dns:%{time_namelookup};tcp:%{time_connect};pre-start:%{time_pretransfer};start:%{time_starttransfer};total:%{time_total};size:%{size_download}' \
		"$mdq_request_url"
	)
	exit_code=$?
	if [ "$exit_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: curl failed (exit code $exit_code $output): $mdq_request_url" >&2
		return 3
	fi
	
	# log timings
	echo "$exit_code $output $entityID" >> "$tmp_log_file"

	# check the HTTP response code
	response_code=$( echo "$output" | $_SED -e 's/^response:\([^;]*\).*$/\1/' )
	if [[ "$response_code" != 200 ]]; then
		echo "ERROR: $FUNCNAME: query failed (response code $response_code): $mdq_request_url" >&2
		return 1
	fi
	
	/bin/cat "$tmp_response_file"
}

#######################################################################
# Construct a request URL per the MDQ Protocol specification.
# See: https://github.com/iay/md-query
#
# Usage: construct_mdq_url <base_url> <percent_encoded_id>
#
# To construct a reference to ALL entities served by the 
# metadata query server, simply omit the second argument.
# (Note: Not all MDQ servers serve such an aggregate.)
#######################################################################
construct_mdq_url () {

	# make sure there are one or two command-line arguments
	if [ $# -lt 1 -o $# -gt 2 ]; then
		echo "ERROR: $FUNCNAME: incorrect number of arguments: $# (1 or 2 required)" >&2
		return 2
	fi
	local base_url=$1
	
	# strip the trailing slash from the base URL if necessary
	#local length="${#1}"
	#if [[ "${base_url:length-1:1}" == '/' ]]; then
	#	base_url="${base_url:0:length-1}"
	#fi
	
	# append the identifier if there is one
	if [ $# -eq 2 ]; then
		echo "${base_url%%/}/entities/$2"
	else
		echo "${base_url%%/}/entities"
	fi
}

#######################################################################
# This function is DEPRECATED. Use percent_encode instead.
#
# URL-encode an arbitrary string.
# See: https://gist.github.com/cdown/1163649
#
# Usage: urlencode <string>
#######################################################################
urlencode () {
	
	# make sure there is one (and only one) command-line argument
	if [ $# -ne 1 ]; then
		echo "ERROR: $FUNCNAME: incorrect number of arguments: $# (1 required)" >&2
		return 2
	fi

	local length="${#1}"
	for (( i = 0; i < length; i++ )); do
		local c="${1:i:1}"
		case "$c" in
			[a-zA-Z0-9.~_-]) printf "$c" ;;
			*) printf '%%%02X' "'$c"
		esac
	done
}
