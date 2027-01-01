#!/usr/bin/env bash
# Deploys an image to an ECS service (ADR 0019): copies the newest task definition
# revision, changes only the image, points the service at the copy, and waits for the
# rollout. Fails if ECS gives up on the new revision and rolls it back.
#
# Usage: api/scripts/deploy-image.sh CLUSTER SERVICE IMAGE
set -euo pipefail

cluster=$1
service=$2
image=$3
container=api
attempts=${DEPLOY_ATTEMPTS:-80} # 80 checks, 15 seconds apart: 20 minutes.
interval=${DEPLOY_INTERVAL:-15}

# The service's name is also its task definition's name (the api-service module). Asking
# for it without a revision returns the newest, which has Terraform's latest settings.
newest=$(aws ecs describe-task-definition --task-definition "$service" \
           --query taskDefinition --output json)

jq -e --arg name "$container" 'any(.containerDefinitions[]; .name == $name)' <<< "$newest" >/dev/null \
  || { echo "::error::the task definition has no container named $container"; exit 1; }

# Drop the fields that AWS adds to a registered revision and doesn't accept back.
revision=$(jq --arg name "$container" --arg image "$image" '
  del(.taskDefinitionArn, .revision, .status, .requiresAttributes, .compatibilities,
      .registeredAt, .registeredBy, .deregisteredAt)
  | (.containerDefinitions[] | select(.name == $name) | .image) = $image
' <<< "$newest")

arn=$(aws ecs register-task-definition --cli-input-json "$revision" \
        --query taskDefinition.taskDefinitionArn --output text)
echo "Registered ${arn##*/} with $image"

aws ecs update-service --cluster "$cluster" --service "$service" \
  --task-definition "$arn" --query service.serviceName --output text >/dev/null

# "aws ecs wait services-stable" isn't enough: a service that has been rolled back is
# stable too. So follow this revision's own rollout.
state=IN_PROGRESS
for _ in $(seq 1 "$attempts"); do
  details=$(aws ecs describe-services --cluster "$cluster" --services "$service" \
              --query 'services[0]' --output json)
  state=$(jq -r --arg arn "$arn" \
            '[.deployments[] | select(.taskDefinition == $arn) | .rolloutState][0] // "REPLACED"' <<< "$details")
  echo "${arn##*/}: $state"
  [ "$state" = IN_PROGRESS ] || break
  sleep "$interval"
done

if [ "$state" != COMPLETED ]; then
  echo "Latest service events, newest first:"
  jq -r '.events[:10][] | "  \(.createdAt)  \(.message)"' <<< "$details"
  echo "::error::${arn##*/} didn't finish rolling out (last state: $state)"
  exit 1
fi
