#!/bin/sh
if [ -z "$1" ]; then
  echo "Please specify node name"
  exit 1
fi

NODE="$1"
IMAGE="alpine"
POD="nsenter-$(env LC_CTYPE=C tr -dc a-z0-9 < /dev/urandom | head -c 6)"
# for mac
#POD="nsenter-$(env LC_ALL=C tr -dc a-z0-9 < /dev/urandom | head -c 6)"
NAMESPACE=""

# Check the node
kubectl get node "$NODE" >/dev/null || exit 1

cat << EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  labels:
    run: $POD
  name: $POD
  namespace: $NAMESPACE
spec:
  containers:
  - command:
    - nsenter
    - --target
    - "1"
    - --mount
    - --uts
    - --ipc
    - --net
    - --pid
    - --
    - bash
    - -l
    image: alpine
    imagePullPolicy: Always
    name: nsenter
    resources: {}
    securityContext:
      privileged: true
    stdin: true
    stdinOnce: true
    tty: true
  dnsPolicy: ClusterFirst
  enableServiceLinks: true
  hostPID: true
  nodeName: $NODENAME
  restartPolicy: Always
EOF

while [ "$Run" != "true" ]
do
  Run=$(kubectl get pod -l run=$POD -o jsonpath='{.items[].status.containerStatuses[].started}')
  sleep 1
done

kubectl exec -it pod/$POD -- sh -c "wget https://raw.githubusercontent.com/jacobbaek/temprepo/refs/heads/main/nfsclientlogs.sh"
