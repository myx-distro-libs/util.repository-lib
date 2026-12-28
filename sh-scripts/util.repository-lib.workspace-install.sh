#!/usr/bin/env sh

####
## Note: this is a special script that is designed to run stand-alone
##        (no location on local file-system) and on unprepared unix machine.
####

WorkspaceBootstrap() {
	bash -ec 'bash -e <(
		url="https://raw.githubusercontent.com/myx/myx.distro-.local/refs/heads/main/sh-scripts/workspace-install.sh"
		command -v curl >/dev/null 2>&1 && curl -fsSL "$url" && exit 0
		command -v fetch >/dev/null 2>&1 && fetch -q -o - "$url" && exit 0
		command -v wget >/dev/null 2>&1 && wget -qO- "$url" && exit 0
		echo "\342\233\224 ERROR: need curl, fetch or wget" >&2; exit 1
	) "$@"' -- "$@"
}

WorkspaceBootstrap --force --git-clone --config-stdin \
<<'WORKSPACE_CONFIG'

    ## Workspace config for: lib/util.repository-lib, a source workspace ##

    # The workspace holds the lib namespace and the foreign namespaces its projects require.
        source root ae3
        source root lib
        source root myx

    # The umbrella project itself, then the tooling the source subsystem runs on.
        source pull lib/util.repository-lib:master:git@github.com:myx-distro-libs/util.repository-lib.git

    # The console runs the installed tooling in `.local`. To run a tooling source tree instead, set it once in the new workspace:
    #   DistroSourceTools --system-config-option --upsert MDLT_CONSOLE_ORIGIN <absolute path of that workspace’s source>

    # The source subsystem answers once.
        source exec env | grep MD ; echo '👋 Source Hello!'
        deploy exec env | grep MD ; echo '👋 Deploy Hello!'

    # The list is the definition of the tree. A fresh clone holds the tooling only, so the index
    # cannot select the namespace's own projects yet. The rows are read from the list by name and
    # a row whose repository does not resolve is skipped with its url named, so the rest still pull.
        source exec test -s "$MMDAPP/source/lib/util.repository-lib/sh-data/repository/remotes-list-lib.txt" || { echo "⛔ ERROR: workspace-install: no remotes-list-lib.txt in lib/util.repository-lib" >&2 ; exit 1 ; }
        source exec rowsGiven=$( while read -r rowPath rowUrl rowBranch ; do [ -n "$rowPath" ] || continue ; [ "${rowPath#\#}" = "$rowPath" ] || continue ; if GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o ConnectTimeout=15 -o BatchMode=yes}" git ls-remote "$rowUrl" </dev/null >/dev/null 2>&1 ; then echo "${rowPath%/} $rowUrl${rowBranch:+ $rowBranch}" ; else echo "🙋 WARNING: workspace-install: skipping ${rowPath%/}: ${rowUrl} does not resolve" >&2 ; fi ; done < "$MMDAPP/source/lib/util.repository-lib/sh-data/repository/remotes-list-lib.txt" )
        source exec test -n "$rowsGiven" || { echo "⛔ ERROR: workspace-install: none of the rows in remotes-list-lib.txt resolves" >&2 ; exit 1 ; }
        source exec printf "%s\n" "$rowsGiven" | Distro DistroImageSync --execute-from-stdin-repo-list

    # The projects just pulled are not in the index until it is ingested.
        source exec Distro DistroSourcePrepare --ingest-distro-index-from-source

WORKSPACE_CONFIG
