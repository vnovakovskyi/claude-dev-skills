# Checklists by kind of change

Step 5 of the skill sends you here when the pull request adds or changes one of
the kinds below. Each list holds the questions that kind of change gets wrong
most often. Answer them against what Step 4 found: the inputs the result
depends on, every path that reaches the changed code, and the life of the data.
A question that does not apply is skipped; one you cannot answer from the code
is named in the result, with what would settle it.

## A cache

- **The key.** Is every input the result depends on in the key: the fields of
  the objects passed in, the tenant, the locale, the user or role, the version
  of the source? Does every path that reaches the cached code pass inputs that
  give the same result for the same key? A path that builds its input another
  way — another loader, a test-only query, a default value — can write a wrong
  entry that everyone then reads.
- **Who may see it.** Can a value cached for one user, role, or tenant be served
  to another?
- **What gets cached on failure.** Errors, timeouts, partial results, empty
  results. An empty result produced while the source is still being written —
  indexing lag, replication lag, eventual consistency — stays wrong for the
  whole time to live.
- **The round trip.** Is every type that can be stored read back equal, with
  the shapes real data has: polymorphic types and their type ids, ignored or
  computed fields, nulls, the biggest value? A value that can be written but not
  read becomes a permanent, silent miss when read errors are treated as misses.
- **Staleness.** What changes the source, and how long do readers see the old
  value? Deleted or renamed things that cached values still link to?
- **Size and neighbours.** Distinct keys per time to live on real traffic,
  times the size of a value, against the store's memory and eviction policy.
  Who else uses the store, and whose keys does the policy push out when it is
  full?
- **When the store fails.** The timeout on the request path: a slow cache can
  cost more than it saves. What happens when the store is down at startup and
  when it goes down at runtime. Do health checks or probes now depend on it?
- **Concurrency.** Many misses for one key at once. A lock that holds only
  inside one process while several run.
- **Deploys.** Entries written by the previous version when the shape of the
  value changes.

## A schema or data migration

- **Order against the release.** Old code on the new schema and new code on the
  old schema both run during a rolling deploy. Does each work?
- **Existing rows.** Defaults, nulls, the backfill, and how long it locks a big
  table.
- **The way back.** Can it be rolled back? Is a destructive step (drop, rename,
  narrowing a type) separate from the code that stops using the old shape?
- **Who applies it, and where.** Automatically on start, by a job, or by hand;
  in which environments; what happens when it runs twice.
- **Queries.** Indexes for the new queries; long locks from building them.

## A message producer or consumer

- **Duplicates.** Is handling the same message twice safe?
- **Order.** Does anything assume an order the broker does not guarantee?
- **Failure.** Retries, the dead-letter path, and a message that always fails.
- **The write and the publish.** Are they in one transaction, or can one happen
  without the other?
- **Compatibility.** Consumers still on the previous version of the message;
  producers still on the previous version during a deploy.

## An endpoint or its authorization

- **Who can call it.** Authentication, authorization per object (can a caller
  reach another user's or tenant's data by changing an id?), and whether it is
  reachable from outside when it should not be — test-only, admin, and internal
  operations included.
- **Input.** Validation, size limits, and what an oversized or malformed input
  does.
- **Output.** What errors and logs reveal: personal data, internals, secrets.
- **Load.** What one call costs, and what many calls in a row cost.

## A call to an external service

- **Timeouts.** Connect and read timeouts set, and short enough for the path it
  is on.
- **Retries.** Backoff, a limit, and no retry of a call that is not safe to
  repeat.
- **Failure.** What the user or the caller sees when the service is slow or
  down; whether a circuit breaker or a fallback is needed.
- **Clients and credentials.** A client or a token created per call instead of
  reused; tokens cached until they expire.
- **Where it runs.** On the request path, or somewhere the latency does not
  reach a user.

## A dependency or framework upgrade

The diff shows version numbers; what breaks is code the pull request does not
touch. The risk the description names is one item on this list, not its edge.

- **What moves.** Compare the dependency tree of the base and the head
  (`mvn dependency:tree`, `npm ls`, the lockfile) and list every major or minor
  jump, transitive ones included: the server, the serializer, the security
  layer, the database driver, the HTTP client. Not only the ones the pull
  request names.
- **What each jump changes.** For each, the behavior changes from its migration
  guide or changelog. Where a guide is silent about something the code relies
  on, compare the library's source at both versions.
- **The request path, layer by layer.** For an inbound request: the server
  (header names and their case, encodings, path normalization, size limits) →
  filters and security → how arguments are bound (header and parameter maps,
  path matching, trailing slashes) → body (de)serialization → error handling →
  the response. The same for outbound calls and for messages. For each layer,
  search the module for code that relies on its old behavior.
- **A test through the real stack.** For each group of endpoints, is there a
  test that sends a real request through the real server, with what real
  clients send: authentication, tenant and other custom headers, in the case
  and shape the clients use? A mocked server (MockMvc, a hand-built request or
  header map) skips the server layer, so a change there passes unseen.
- **Before and after.** When the pull request compares the old and new
  versions, check that the comparison used those real requests, not only the
  unauthenticated or error paths.
- **Where the new versions come from.** For a refresh that takes whatever is
  newest: how old each new release is (the registry's publish time against
  the commit time), whether install scripts run, and whether anything delays
  fresh releases. A version a few hours old has not been seen by anyone yet.
- **What proves it.** Which check on the pull request installs from the new
  lockfile, and which one builds the artifact that ships. Unit tests and lint
  do neither; when no check does, that is the finding.

## A timeout, limit, or other tuning value

A timeout, a pool or batch size, a retry count, a time to live, a rate limit —
whether the pull request sets it or a review suggests it.

- **Every place it applies.** One setting often bounds more than the call it
  was set for: a client's request timeout can also bound connecting and the
  handshake at startup, a pool size can cap startup, a retry count multiplies a
  timeout. Find every use in the library's documentation or source, and check
  the value on each.
- **The slowest legitimate case.** Compare the value with the worst normal
  case, not the typical one: a cold start, the first connection, failover, the
  biggest payload, the high percentiles of a measured latency. Measure it
  (`measuring.md`) rather than estimate it.
- **Units and scope.** Milliseconds or seconds; per instance or in total; per
  request, per batch, or per attempt.
- **Against its neighbours.** A caller that gives up before the callee's
  retries end; a lock or lease that expires before the work does; a time to
  live shorter than the refresh; a backoff longer than the window something
  watches it in.
- **What happens at the limit.** An error the caller handles, a retry, or a
  service that cannot start.

## An alert or monitoring rule

- **Against the rhythm of what it watches.** Compare the window and the
  pending duration with the cadence of the thing measured: retries and their
  backoff, job schedules, the scrape interval. A window shorter than the gap
  between two attempts makes the alert fire and resolve on every attempt; a
  long one hides a short outage.
- **A failure walked through.** Take a real failure and its recovery: when the
  rule fires, whether it stays firing while the problem lasts, when it
  resolves, and what it does after a restart or a deploy (counters reset,
  series disappear).
- **No data.** What the rule does when the series is missing: the service is
  down, not deployed yet, or the metric was renamed.
- **Labels.** Whether one incident splits into many alerts or different ones
  merge into one, and whether the labels the text and the routing use are on
  the series.
- **The text.** It names what broke and the first step to take, and the step
  holds for every case the rule covers, not only the common one. Check the
  behavior above before the wording.

## A build or CI change

- **Flags against the tool versions.** A flag the build relies on (skip the
  tests, offline, a profile) is honored by a particular version of a particular
  plugin or tool. Check which one honors it at the versions in the build, and
  whether an upgrade already on its way (a dependency bot, a parent version, a
  new runner image) changes that. An explicit guard is cheap now and an outage
  later.
- **Every build that runs it.** Local, pull request CI, image build, release,
  and scheduled jobs: the working directory, environment variables,
  credentials, and caches each of them has.
- **What the artifact contains.** Compare the artifact or image of the base and
  the head when the change can alter it: files, versions, timestamps, the
  entry point.
