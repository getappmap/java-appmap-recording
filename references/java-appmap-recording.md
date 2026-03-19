# Java AppMap Recording Reference

## Required Agent Hookup

The AppMap Java agent must be loaded when the JVM starts.

- Default local agent path installed by the AppMap VS Code extension: `$HOME/.appmap/lib/java/appmap.jar`
- Direct JVM argument form: `-javaagent:$HOME/.appmap/lib/java/appmap.jar`
- When launching a JAR directly, the agent must be active before application code starts

## Core System Properties

- `appmap.recording.auto=true`: record the whole process from startup to exit, best reserved for small utilities and short-lived scripts
- `appmap.recording.requests=true`: emit request recordings for supported servlet-based apps
- `appmap.output.directory=...`: choose where `.appmap.json` files are written
- `appmap.recording.name=...`: populate AppMap metadata name
- `appmap.recording.file=...`: choose the emitted AppMap file name
- `appmap.config.file=...`: point to a non-default `appmap.yml`
- `appmap.debug=true`: enable agent debug logging

## Minimal appmap.yml Pattern

```yaml
name: my-java-app
language: java
appmap_dir: tmp/appmap
packages:
  - path: com.example.app
```

## Practical Notes

- If `appmap.yml` is missing, the Java agent can create a minimal config on first run. Edit it only when the defaults do not match the real package roots or output location.
- If no AppMap files are produced, the most common cause is that `packages` does not match the application package roots.
- `JAVA_TOOL_OPTIONS` is a practical way to inject the agent into `java`, Maven, and Gradle launches without rewriting the command shape.
- For Java test recording in VS Code, the AppMap extension documents using the built-in `Testing` view to run tests with AppMap enabled.
- Request recording requires an actually handled HTTP request after startup.
- Remote recording requires a supported servlet container and the app must remain running while the recording is started and stopped externally.
- Process recording is usually too verbose for long-running HTTP servers and is better treated as an explicit, narrow-use option.