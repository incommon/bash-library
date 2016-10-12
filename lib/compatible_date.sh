#!/bin/bash

#######################################################################
# Copyright 2012--2016 Tom Scavo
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
# A compatibility wrapper around the date command.
#
# This script refers to the "canonical dateTime string format" given by:
#
#   YYYY-MM-DDThh:mm:ssZ
#
# where "T" and "Z" are literals. Such a date is implicitly an UTC
# dateTime string.
#
# This script is compatible with Mac OS and GNU/Linux.
#######################################################################

# today's date (UTC) in canonical string format (YYYY-MM-DD)
date_today () {
	local dateStr

	dateStr=$( /bin/date -u +%Y-%m-%d )

	local exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: ${0##*/}:date_today failed to produce date string" >&2
		return $exit_status
	fi

	echo $dateStr
	return 0
}

# NOW in locale-specific string format
dateTime_now_locale () {
	local dateStr

	dateStr=$( /bin/date )

	local exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: ${0##*/}:dateTime_now_locale failed to produce date string" >&2
		return $exit_status
	fi

	echo $dateStr
	return 0
}

# NOW in canonical dateTime string format
dateTime_now_canonical () {
	local dateStr

	dateStr=$( /bin/date -u +%Y-%m-%dT%TZ )

	local exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: ${0##*/}:dateTime_now_canonical failed to produce date string" >&2
		return $exit_status
	fi

	echo $dateStr
	return 0
}

# on a 32-bit system, the maximum representable dateTime in canonical string format
dateTime_max32_canonical () {
	echo 2038-01-19T03:14:07Z
	return 0
}

# convert openssl dateTime string to canonical dateTime string
dateTime_openssl2canonical () {
	local in_date="$1"
	if [ -z "${in_date}" ] ; then
		echo "ERROR: ${0##*/}:dateTime_openssl2canonical requires command-line arg" >&2
		return 1
	fi

	local dateStr
	if [[ ${OSTYPE} = darwin* ]] ; then
		dateStr=$( /bin/date -ju -f "%b %e %T %Y GMT" "${in_date}" +%Y-%m-%dT%TZ )
	elif [[ ${OSTYPE} = linux* ]] ; then
		# GNU date(1) understands openssl implicitly
		dateStr=$( /bin/date -u -d "${in_date}" +%Y-%m-%dT%TZ )
	else
		echo "Error: OS not supported: ${OSTYPE}" >&2
		return 1
	fi

	local exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: ${0##*/}:dateTime_openssl2canonical failed to convert date string ${in_date}" >&2
		return $exit_status
	fi

	echo $dateStr
	return 0
}

# convert apache dateTime string to canonical dateTime string
dateTime_apache2canonical () {
	local in_date="$1"
	if [ -z "${in_date}" ] ; then
		echo "ERROR: ${0##*/}:dateTime_openssl2canonical requires command-line arg" >&2
		return 1
	fi

	local dateStr
	if [[ ${OSTYPE} = darwin* ]] ; then
		dateStr=$( /bin/date -ju -f "%a, %e %b %Y %T GMT" "${in_date}" +%Y-%m-%dT%TZ )
	elif [[ ${OSTYPE} = linux* ]] ; then
		# GNU date(1) understands apache implicitly UNTESTED
		dateStr=$( /bin/date -u -d "${in_date}" +%Y-%m-%dT%TZ )
	else
		echo "Error: OS not supported: ${OSTYPE}" >&2
		return 1
	fi

	local exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: ${0##*/}:dateTime_openssl2canonical failed to convert date string ${in_date}" >&2
		return $exit_status
	fi

	echo $dateStr
	return 0
}

# convert canonical dateTime string to seconds past the epoch
dateTime_canonical2secs () {
	local in_date="$1"
	if [ -z "${in_date}" ] ; then
		echo "ERROR: ${0##*/}:dateTime_canonical2secs requires command-line arg" >&2
		return 1
	fi

	local secs
	if [[ ${OSTYPE} = darwin* ]] ; then
		secs=$( /bin/date -ju -f %Y-%m-%dT%TZ "${in_date}" +%s )
	elif [[ ${OSTYPE} = linux* ]] ; then
		# The GNU date(1) command will not parse a "canonical dateTime
		# string" so we convert the input string to a string that the
		# GNU date(1) command will understand: 'YYYY-MM-DD hh:mm:ss UTC'
		in_date=$( echo ${in_date} | /bin/sed 's/^\([^T]*\)T\([^Z]*\)Z$/\1 \2 UTC/' )
		secs=$( /bin/date -u -d "${in_date}" +%s )
	else
		echo "Error: OS not supported: ${OSTYPE}" >&2
		return 1
	fi

	local exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: ${0##*/}:dateTime_canonical2secs failed to convert date string ${in_date}" >&2
		return $exit_status
	fi

	echo $secs
	return 0
}

# convert seconds past the epoch to canonical dateTime string
dateTime_secs2canonical () {
	local in_secs="$1"
	if [ -z "${in_secs}" ] ; then
		echo "ERROR: ${0##*/}:dateTime_secs2canonical requires command-line arg" >&2
		return 1
	fi

	local dateStr
	if [[ ${OSTYPE} = darwin* ]] ; then
		dateStr=$( /bin/date -ju -r ${in_secs} +%Y-%m-%dT%TZ )
	elif [[ ${OSTYPE} = linux* ]] ; then
		dateStr=$( /bin/date -u -d "1970-01-01 ${in_secs} seconds" +%Y-%m-%dT%TZ )
	else
		echo "Error: OS not supported: ${OSTYPE}" >&2
		return 1
	fi

	local exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: ${0##*/}:dateTime_secs2canonical failed to convert seconds ${in_secs}" >&2
		return $exit_status
	fi

	echo $dateStr
	return 0
}
