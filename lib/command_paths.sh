#!/bin/bash

#######################################################################
# Copyright 2013--2016 Internet2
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
# This script is deprecated. Use core_lib.sh instead.
#######################################################################

export COMMAND_PATHS=true

#######################################################################
# A shell script that specifies the absolute path to each shell
# command file.
# 
# For example, instead of writing code such as:
# 
#   cat $file | grep $pattern
# 
# we write this instead:
# 
#   $_CAT $file | $_GREP $pattern
# 
# Scripts written in this way do not depend on the underlying PATH
# and therefore function well across platforms and as cron jobs.
#
# This script is compatible with Mac OS and GNU/Linux.
#######################################################################

# commands with compatible paths
_BASE64=/usr/bin/base64
_BC=/usr/bin/bc
_CAT=/bin/cat
_CMP=/usr/bin/cmp
_CP=/bin/cp
_CURL=/usr/bin/curl
_DATE=/bin/date
_DD=/bin/dd
_DIFF=/usr/bin/diff
_DIRNAME=/usr/bin/dirname
_ECHO=/bin/echo  # also a bash builtin
_FIND=/usr/bin/find
_HEAD=/usr/bin/head
_LS=/bin/ls
_MKDIR=/bin/mkdir
_MV=/bin/mv
_OPENSSL=/usr/bin/openssl
_PRINTF=/usr/bin/printf  # also a bash builtin
_RM=/bin/rm
_RMDIR=/bin/rmdir
_TAIL=/usr/bin/tail
_TEE=/usr/bin/tee
_TR=/usr/bin/tr
_UNIQ=/usr/bin/uniq
_WC=/usr/bin/wc
_XARGS=/usr/bin/xargs
_XSLTPROC=/usr/bin/xsltproc

# commands with incompatible paths
if [[ ${OSTYPE} = darwin* ]] ; then

	_AWK=/usr/bin/awk
	_BASENAME=/usr/bin/basename
	_CUT=/usr/bin/cut
	_GREP=/usr/bin/grep
	_GZIP=/usr/bin/gzip
	_GUNZIP=/usr/bin/gunzip
	_MKTEMP=/usr/bin/mktemp
	_MORE=/usr/bin/more
	_SED=/usr/bin/sed
	_SEDEXT="/usr/bin/sed -E"
	_SORT=/usr/bin/sort
	_TOUCH=/usr/bin/touch

elif [[ ${OSTYPE} = linux* ]] ; then

	_AWK=/bin/awk
	_BASENAME=/bin/basename
	_CUT=/bin/cut
	_GREP=/bin/grep
	_GZIP=/bin/gzip
	_GUNZIP=/bin/gunzip
	_MKTEMP=/bin/mktemp
	_MORE=/bin/more
	_SED=/bin/sed
	_SEDEXT="/bin/sed -r"
	_SORT=/bin/sort
	_TOUCH=/bin/touch

else
	echo "ERROR: OS not supported: ${OSTYPE}" >&2
	exit 1
fi
