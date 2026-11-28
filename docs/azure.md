# Azure notes

The intended deployment is a small Linux VM, not a Container App: REALITY needs
a raw TCP listener, and Container Apps only provides raw TCP with a VNet and
private ingress.

## Status of the current account

On 2026-11-27 the only subscription (`Azure for Students`,
`79c92dff-6ece-4548-ab58-5c10c0f608ab`) was **Disabled**, so `az group create`
failed with:

```
ERROR: (ReadOnlyDisabledSubscription) The subscription ... is disabled and
therefore marked as read only.
```

No Azure resources were created. Re-enable it at:

- https://portal.azure.com/#view/Microsoft_Azure_Billing/SubscriptionsBlade
- https://aka.ms/azurestudent (renew/verify student status)

Oracle Cloud Always Free or any cheap VPS is an equivalent fallback.

## Provisioning (after the subscription is enabled)

```bash
az login
az account set --subscription 79c92dff-6ece-4548-ab58-5c10c0f608ab
az group create --name sidestep-tunnel --location centralindia
az vm create \
  --resource-group sidestep-tunnel \
  --name sidestep-vps \
  --image Ubuntu2204 \
  --size Standard_B1s \
  --admin-username azureuser \
  --generate-ssh-keys
az vm open-port --resource-group sidestep-tunnel --name sidestep-vps --port 443 --priority 1001
```

Then SSH in, install Docker, clone this repository, generate `.env`, set
`SERVER_ADDR` to the VM public IP and `SERVER_PORT=443`, and run:

```bash
docker compose up -d --build server
```

`Standard_B1s` (1 vCPU, 1 GiB) is enough for a few users and ordinary downloads.
For heavy Steam downloads choose a larger burstable size and watch the egress
allowance.

## Why not Azure Container Apps

- HTTP/HTTPS/WebSocket ingress terminates TLS and has a 240-second request
  timeout; it cannot carry arbitrary long-lived TCP.
- Raw TCP ingress requires a VNet and private environment.
- Scale-to-zero disconnects sessions; always-on replicas exceed the free grant
  at 0.25 vCPU.
- A VM gives a stable public IP, full TCP, and predictable egress.

## Security group

Only expose:

- TCP 443 (tunnel)
- TCP 22 (SSH, preferably restricted to your address)

Do not expose the container's internal 8443 or any management port.
