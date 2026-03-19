#!/usr/bin/env bash
set -euo pipefail

agent_path="${HOME}/.appmap/lib/java/appmap.jar"
cwd=""
mode="none"
output_dir=""
recording_name=""
recording_file=""
config_file=""
debug="false"

usage() {
  cat <<'EOF'
Usage:
  run-java-with-appmap.sh [options] -- <command> [args...]

Options:
  --cwd PATH              Working directory for the launch command
  --agent PATH            Path to appmap-agent jar
  --mode MODE             request | process | remote | none
  --output-dir PATH       Value for -Dappmap.output.directory
  --recording-name NAME   Value for -Dappmap.recording.name
  --recording-file FILE   Value for -Dappmap.recording.file
  --config FILE           Value for -Dappmap.config.file
  --debug                 Enable -Dappmap.debug=true
  --help                  Show this help

Examples:
  run-java-with-appmap.sh --mode request -- ./mvnw spring-boot:run
  run-java-with-appmap.sh --cwd ./demo --mode request -- ./mvnw spring-boot:run
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --cwd)
      cwd="$2"
      shift 2
      ;;
    --agent)
      agent_path="$2"
      shift 2
      ;;
    --mode)
      mode="$2"
      shift 2
      ;;
    --output-dir)
      output_dir="$2"
      shift 2
      ;;
    --recording-name)
      recording_name="$2"
      shift 2
      ;;
    --recording-file)
      recording_file="$2"
      shift 2
      ;;
    --config)
      config_file="$2"
      shift 2
      ;;
    --debug)
      debug="true"
      shift
      ;;
    --help)
      usage
      exit 0
      ;;
    --)
      shift
      break
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [ "$#" -eq 0 ]; then
  echo "No command provided." >&2
  usage >&2
  exit 2
fi

if [ ! -f "$agent_path" ]; then
  echo "AppMap Java agent not found at: $agent_path" >&2
  echo "Install the AppMap extension or pass --agent PATH." >&2
  exit 1
fi

if [ -n "$cwd" ]; then
  cd "$cwd"
fi

appmap_opts=("-javaagent:${agent_path}")

case "$mode" in
  process)
    appmap_opts+=("-Dappmap.recording.auto=true")
    ;;
  request)
    appmap_opts+=("-Dappmap.recording.requests=true")
    ;;
  remote|none)
    ;;
  *)
    echo "Unsupported mode: $mode" >&2
    exit 2
    ;;
esac

if [ -n "$output_dir" ]; then
  appmap_opts+=("-Dappmap.output.directory=${output_dir}")
fi

if [ -n "$recording_name" ]; then
  appmap_opts+=("-Dappmap.recording.name=${recording_name}")
fi

if [ -n "$recording_file" ]; then
  appmap_opts+=("-Dappmap.recording.file=${recording_file}")
fi

if [ -n "$config_file" ]; then
  appmap_opts+=("-Dappmap.config.file=${config_file}")
fi

if [ "$debug" = "true" ]; then
  appmap_opts+=("-Dappmap.debug=true")
fi

joined_opts="${appmap_opts[*]}"

if [ -n "${JAVA_TOOL_OPTIONS:-}" ]; then
  export JAVA_TOOL_OPTIONS="${joined_opts} ${JAVA_TOOL_OPTIONS}"
else
  export JAVA_TOOL_OPTIONS="${joined_opts}"
fi

echo "Running with JAVA_TOOL_OPTIONS=${JAVA_TOOL_OPTIONS}" >&2
exec "$@"