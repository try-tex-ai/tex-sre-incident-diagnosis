# Database connections exhausted

Requests wait for, or time out getting, a database connection. Logs say
"pool timeout", "QueuePool limit", "too many connections" or similar.

1. **The service's pool or the database's limit?** The service's pool
   size times its instances, against the database's `max_connections`.
   If the database has room, the service's own pool is too small or its
   connections are held too long.
2. **Was the pool changed?** Deploys and config in the last day: a pool
   size, timeout or ORM setting. A change made overnight shows at the
   next traffic peak, not when it shipped.
3. **Are connections held?** Long transactions, slow queries and
   connections idle in transaction on the database.
4. **The database itself:** CPU, connections, replication lag. A
   database at its own limit refuses every service, not one.

Raising the pool back, or rolling back the change that shrank it, is a
person's call.
