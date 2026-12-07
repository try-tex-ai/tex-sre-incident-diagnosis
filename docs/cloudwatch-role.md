# The CloudWatch role

Tex assumes this role for each of the agent's sessions, with your org's
id as the external id. Its policy is everything the agent's `aws` CLI
may do.

1. Make a role whose name begins `glen-tool-`, such as
   `glen-tool-cloudwatch-read`. IAM asks for a trust policy to make it:
   give it any placeholder, which step 2 replaces. Then set
   `cloudwatch = { role = "<the role's ARN>", region = "us-east-1" }`.
2. Run `terraform apply`, then open the `cloudwatch` tool in Tex. Its page
   shows the trust policy the role needs: Tex's principal, your org's id
   as the external id, and the `org_id` session tag that keeps other orgs
   out. Give the role exactly that trust policy.
3. Give it only reads:

   ```json
   {
     "Version": "2012-10-17",
     "Statement": [{
       "Effect": "Allow",
       "Action": [
         "cloudwatch:DescribeAlarms",
         "cloudwatch:DescribeAlarmHistory",
         "cloudwatch:GetMetricData",
         "cloudwatch:GetMetricStatistics",
         "cloudwatch:ListMetrics",
         "logs:DescribeLogGroups",
         "logs:DescribeLogStreams",
         "logs:StartQuery",
         "logs:GetQueryResults",
         "logs:StopQuery",
         "logs:FilterLogEvents"
       ],
       "Resource": "*"
     }]
   }
   ```

   To narrow it to your services' log groups, narrow `Resource` only for
   `logs:StartQuery`, `logs:FilterLogEvents` and `logs:DescribeLogStreams`:
   the other actions take no log group.
