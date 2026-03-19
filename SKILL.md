---
name: java-appmap-recording
description: 'Run a Java application, JAR, Maven goal, or Gradle task with the AppMap Java agent enabled to record execution. Use when you need to launch Java with -javaagent, verify or adjust auto-created appmap.yml, run request or test recording, or opt into process recording for small utilities and targeted scripts.'
argument-hint: 'Describe the working directory, launch command, recording mode, output directory, and any desired recording name or file. Prefer request or test recording unless the target is a small script.'
---

# Java AppMap Recording

## What This Skill Does

This skill helps the agent run a Java application with the AppMap Java agent attached so execution is recorded into AppMap files.

Use it for:
- Running a plain `java` command with AppMap enabled
- Launching a JAR with `-javaagent` applied correctly
- Running Java tests through an existing `com.appland:appmap-maven-plugin` or Gradle AppMap integration already declared by the project
- Starting Java apps through Maven or Gradle by injecting AppMap JVM options
- Enabling whole-process recording with `appmap.recording.auto=true` for small utilities or targeted scripts
- Running or guiding Java test recording, including VS Code Testing integration
- Directing output into a known AppMap directory

## Inputs To Collect

Before running anything, collect these inputs from the user request or repository context:
- Working directory for the Java project
- Launch command to execute
- Recording mode: `test`, `request`, `remote`, `process`, or `none`
- Desired AppMap output directory, if it should differ from the default
- Optional recording name or file name
- Whether an existing or auto-created `appmap.yml` needs adjustment

## Decision Points

1. If the user provided a direct JVM command such as `java -jar app.jar`, prefer a direct launch.
2. If the user wants runtime request recording and a packaged JAR already exists, prefer `java -jar` over `spring-boot:run` or `gradle bootRun` so the app JVM is instrumented without routing through the build tool.
3. If the project already declares AppMap build integration for tests, such as `com.appland:appmap-maven-plugin`, prefer the native test command first because it records the forked test JVM without instrumenting Maven itself.
4. If running through Maven or Gradle is unavoidable, do not use `JAVA_TOOL_OPTIONS` because it instruments the build tool JVM itself and can cause class-loading failures. Instead, inject the agent only into the forked application or test JVM using build-tool-specific mechanisms: command-line JVM arg flags, build file task configuration, or as a last resort a minimal edit to the build file.
5. If the goal is test recording inside VS Code, prefer the built-in Java Testing flow provided by the AppMap extension rather than the helper script.
6. If the app is a supported servlet-based web app and the user wants runtime recordings, prefer request recording instead of process recording.
7. If the first live request is redirected to a login page or rejected by security, treat that as a shallow infrastructure trace and drive an authenticated or otherwise authorized request next.
8. Use process recording only for small utilities, short-lived CLIs, or tightly targeted scripts. Avoid it for long-running HTTP servers because the AppMaps become too verbose to be useful.
9. If `appmap.yml` is missing, note that the agent can auto-create a minimal file. Only create or edit one manually when the generated package roots or output settings need correction.

## Procedure

1. Verify prerequisites.
   - Check that `java` is available.
   - Check that the AppMap Java agent JAR exists at `$HOME/.appmap/lib/java/appmap.jar`, unless the user supplied another path.
   - Check whether `appmap.yml` exists in the chosen working directory.
   - Check whether the build already includes AppMap test integration, for example `com.appland:appmap-maven-plugin` in `pom.xml`.
2. Decide whether VS Code test integration is the right path.
   - If the user wants test recording from VS Code and the Java tests appear in the Testing view, prefer that workflow.
   - The AppMap VS Code extension documents that Java tests can be run from the Testing section with AppMap enabled.
3. If `appmap.yml` is missing, allow the agent to auto-create a minimal config on first run. Review and edit it only if package roots, excludes, or `appmap_dir` need to change.
4. Choose the recording mode.
   - `test`: prefer VS Code Testing integration for Java, then prefer the project's existing Maven or Gradle AppMap plugin integration if present, and only then fall back to wrapping the build tool with the helper script
   - `request`: add `-Dappmap.recording.requests=true`
   - `process`: add `-Dappmap.recording.auto=true`, but only for small or short-lived programs
   - `remote`: run with the agent attached and keep the app running so remote recording can be started separately
5. Build the launch environment.
   - If the project already uses the AppMap Maven plugin for tests, run the normal Maven test command first and let the plugin attach the agent.
   - For runtime request recording, prefer launching the packaged application directly, for example `java -jar target/app.jar`, when that artifact already exists.
   - If a direct `java -jar` launch is available, use the helper script to attach the agent cleanly.
   - If running through Maven or Gradle is unavoidable and no AppMap build plugin is present, use build-tool-specific JVM arg passing rather than `JAVA_TOOL_OPTIONS` (see _Attaching the agent through a build tool_ below).
   - Set `appmap.output.directory` when the output location needs to be explicit.
   - Set `appmap.recording.name` and `appmap.recording.file` only when the user needs stable names.
6. Run the command from the target working directory.
7. Verify results.
   - Confirm the process started successfully.
   - Confirm AppMap output was written to the expected directory.
   - For request recording, look for output under a recorder-specific subdirectory such as `request_recording/`, not only directly under the top-level output directory.
   - If no AppMap was produced, inspect agent path, package selection, and whether the app actually exercised instrumented code.
   - For request recording, make at least one HTTP request.
   - If the first request only captures filters, redirects, or security middleware, perform an authenticated request that reaches the target controller or service path.
   - For test recording, confirm the test framework run produced test-case AppMaps rather than only process output.

## Standard Launch Pattern

Prefer the project's native AppMap test plugin if it already exists. Use the helper script when the project does not already wire AppMap into Maven or Gradle, or when you need to attach the Java agent to a non-test launch.

For Maven test recording with an existing AppMap plugin declaration:

```bash
./mvnw test -Dtest=com.example.MyTest
```

Use the helper script and place the target command after `--`.

```bash
./.github/skills/java-appmap-recording/scripts/run-java-with-appmap.sh \
  --cwd /path/to/project \
   --mode request \
  --output-dir tmp/appmap \
  -- \
  java -jar target/app.jar
```

Examples:

```bash
./.github/skills/java-appmap-recording/scripts/run-java-with-appmap.sh \
  --cwd /path/to/project \
   --mode request \
  -- \
  ./mvnw spring-boot:run
```

```bash
./.github/skills/java-appmap-recording/scripts/run-java-with-appmap.sh \
  --cwd /path/to/project \
  --mode request \
  --output-dir tmp/appmap \
  -- \
  ./gradlew bootRun
```

For a small utility or short-lived script where whole-process capture is actually useful:

```bash
./.github/skills/java-appmap-recording/scripts/run-java-with-appmap.sh \
   --cwd /path/to/project \
   --mode process \
   --recording-name startup \
   -- \
   java -jar target/tool.jar
```

For Java test recording in VS Code:
- Open the `Testing` view
- Run the Java tests from that panel after installing the AppMap extension
- Expect test-case AppMaps to appear in the AppMap view

For Java test recording with an existing Maven AppMap plugin:
- Run the normal Maven test command from the project root
- Expect per-test `.appmap.json` files under the configured `appmap_dir`, commonly in a `junit/` subdirectory

### Attaching the agent through a build tool

When running through Maven or Gradle is unavoidable, target only the forked application or test JVM rather than the build tool itself. Work through the following options in order.

**Option 1 — Maven `spring-boot:run` (app JVM only)**

Pass the agent through the plugin's dedicated JVM argument property so only the application process is instrumented:

```bash
./mvnw spring-boot:run \
  -Dspring-boot.run.jvmArguments="-javaagent:${HOME}/.appmap/lib/java/appmap.jar -Dappmap.recording.requests=true"
```

**Option 2 — Maven Surefire/Failsafe test fork (test JVM only)**

Pass the agent through Surefire's `argLine` property, which applies only to the forked test process:

```bash
./mvnw test \
  -DargLine="-javaagent:${HOME}/.appmap/lib/java/appmap.jar"
```

**Option 3 — Gradle `bootRun` or `test` task (task JVM only)**

Gradle `bootRun` and `test` both accept `--jvm-args` on the command line (Gradle 8+), or you can pass the agent as a system property if the build file forwards it:

```bash
./gradlew bootRun --jvm-args="-javaagent:${HOME}/.appmap/lib/java/appmap.jar -Dappmap.recording.requests=true"
```

For older Gradle, or when `--jvm-args` is not available, define the argument in the task block instead (see Option 4).

**Option 4 — Edit the build file (last resort)**

If no command-line mechanism works, add the agent directly to the relevant task configuration and revert the change afterwards:

For Maven (`pom.xml`), add to the `spring-boot-maven-plugin` configuration:

```xml
<configuration>
  <jvmArguments>-javaagent:${user.home}/.appmap/lib/java/appmap.jar</jvmArguments>
</configuration>
```

For Gradle (`build.gradle` / `build.gradle.kts`):

```groovy
tasks.named('bootRun') {
  jvmArgs "-javaagent:${System.getProperty('user.home')}/.appmap/lib/java/appmap.jar"
}
```

## Completion Checks

Treat the task as complete only when all of these are true:
- The launch command ran with the AppMap agent attached
- The requested recording mode was enabled
- At least one `.appmap.json` file was produced, or the user was shown the concrete blocker
- Any generated or auto-created `appmap.yml` is aligned with the actual Java package roots

## Troubleshooting

- If the user launches with `java -jar`, make sure the agent is applied before the JVM starts. The helper script handles this through `JAVA_TOOL_OPTIONS`.
- If the goal is live request recording and the project already has a packaged JAR, prefer launching that JAR directly instead of `spring-boot:run` to avoid unnecessary build-tool involvement.
- If the project already declares the AppMap Maven plugin, prefer that plugin for command-line test recording before wrapping Maven with `JAVA_TOOL_OPTIONS`.
- If no files are written, verify that `appmap.yml` instruments the correct packages.
- If a web app starts but no request AppMaps appear, make at least one HTTP request after startup and check recorder-specific output paths such as `request_recording/`.
- If the request AppMap only shows filters, redirects, or login handling, the request may not have reached the application code you intended to inspect. Follow the real auth flow and capture a request that returns the protected resource.
- If request logging is enabled in the application, AppMap may capture sensitive request payload details that the app logs expose, including passwords or CSRF tokens. Treat login and similar flows as potentially sensitive and inspect the app's request-logging configuration before sharing recordings.
- If test recording in VS Code does not produce AppMaps, verify the AppMap extension is installed and use the Java `Testing` view rather than a plain debug launch.
- If you used `JAVA_TOOL_OPTIONS` and Maven or Gradle is failing with class-loading or repository-resolution errors, the build tool JVM is being instrumented as well as the application JVM. Switch to a build-tool-specific injection method (`-Dspring-boot.run.jvmArguments`, `-DargLine`, Gradle `--jvm-args`, or task configuration) so only the forked application or test JVM receives the agent. Use the project's existing AppMap Maven or Gradle plugin if one is already declared, as that is the cleanest solution.
- If the JVM reports agent or class-loading issues, review [references/java-appmap-recording.md](./references/java-appmap-recording.md).

## References

- [Java AppMap recording reference](./references/java-appmap-recording.md)
- [Launcher script](./scripts/run-java-with-appmap.sh)