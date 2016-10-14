# Bash Library

A library of re-usable bash scripts

## Contents

Executables:

* cget.sh

Library files:

* command_paths.sh
* compatible_date.sh
* compatible_mktemp.sh
* conditional_get.sh
* extract_entity.xsl
* http_tools.sh
* md_tools.sh

## Installation

Download the source, change directory to the source directory, and install the source into ``/tmp`` as follows:

```Shell
$ export BIN_DIR=/tmp/bin
$ export LIB_DIR=/tmp/lib
$ ./install.sh $BIN_DIR $LIB_DIR
```

or install into your home directory:

```Shell
$ export BIN_DIR=$HOME/bin
$ export LIB_DIR=$HOME/lib
$ ./install.sh $BIN_DIR $LIB_DIR
```

An installation directory will be created if it doesn't already exist.

## Compatibility

Shell scripts are compatible with GNU/Linux and Mac OS. XSLT scripts are written in XSLT 1.0.

## Dependencies

None
