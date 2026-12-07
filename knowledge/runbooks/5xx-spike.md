# 5xx spike

A service returns more server errors than normal.

1. **Is it one endpoint or all?** Split the error rate by route. One
   route points at its code or its dependency; all routes point at the
   host, the database or a shared dependency.
2. **What changed before it began?** Deploys, config changes, feature
   flags and traffic in the 30 minutes before. A change after the first
   errors is not the cause.
3. **Which error?** The newest Sentry issues and the most frequent log
   errors since the start. A timeout to a dependency reads differently
   from an exception in the service's own code.
4. **Is a dependency failing?** Its own error rate and latency. If it is
   fine, the problem is between the service and it: pools, DNS, network.
5. **Is it the hosts?** CPU, memory, restarts, and unhealthy targets
   behind the load balancer.

Roll back a deploy that began just before the errors and matches their
route; that is a person's call, never the agent's.
