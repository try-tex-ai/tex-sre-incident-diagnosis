# Latency

A service's p99 or p95 latency is above its threshold.

1. **Which percentile moved?** p99 alone up is often one slow dependency
   or a lock; p50 up too means everything is slower.
2. **Traffic:** a rise in requests a minute can make a fixed pool or a
   single slow query show. Compare with the same time last week.
3. **Saturation:** CPU, memory, thread or connection pools in use against
   their limits. A pool at its limit makes every request wait.
4. **Dependencies:** the latency of each database, cache and service it
   calls. The slowest one that moved first is the candidate.
5. **What changed before:** deploys, config, schema migrations, a new
   index or query plan.
