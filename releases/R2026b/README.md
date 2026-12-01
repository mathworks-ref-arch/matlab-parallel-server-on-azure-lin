# MATLAB Parallel Server on Azure (Linux VM)

## Step 1. Deploy the Template

Click the **Deploy to Azure** button below to deploy the cloud resources on Azure&reg;. Doing so opens the Azure Portal in your web browser.

<a href="https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2Fmathworks-ref-arch%2Fmatlab-parallel-server-on-azure-lin%2Fmaster%2Freleases%2FR2026b%2Fazuredeploy-R2026b.json" target="_blank"><img src="https://aka.ms/deploytoazurebutton"/></a>

> Cluster Platform: Ubuntu Server 24.04 LTS

> MATLAB&reg; Release: R2026b

## Step 2. Configure the Cloud Resources
Clicking the **Deploy to Azure** button opens the "Custom deployment" page in your browser. You can configure the parameters on this page. It is easier to complete the steps if you position these instructions and the Azure Portal window side by side. Create a new resource group by clicking **Create New**. Alternatively, you can select an existing resource group, but doing so can cause conflicts if resources are already deployed in it.

1. Specify and check the default settings for these resource parameters.

| Parameter Label | Description |
| --------------- | ----------- |
| **Cluster Name** | Name to use for this cluster. This name is shown in MATLAB as the cluster profile name. |
| **Num Worker Nodes** | Number of Azure virtual machines to start for the workers to run on. |
| **Min Worker Nodes** | Minimum number of running Azure virtual machines. |
| **Max Worker Nodes** | Maximum number of running Azure virtual machines. |
| **Num Workers Per Node** | Number of MATLAB workers to start on each virtual machine (VM). Specify 1 worker for every 2 vCPUs so that each physical core has one worker. For example, a Standard_D64s_v3 virtual machine has 64 vCPUs, so it can support 32 MATLAB workers. See https://learn.microsoft.com/azure/virtual-machines/sizes for details on vCPUs for each VM size. |
| **Headnode VM Size** | Azure virtual machine (VM) size to use for the head node, which runs the job manager. No workers are started on this node, so this can be a smaller VM type than the worker nodes. By default, the heap memory for the job manager is set between 1024 MiB and a maximum of half of the VM memory, depending on the total number of MATLAB workers. See https://learn.microsoft.com/azure/virtual-machines/sizes for a list of VMs. |
| **Worker VM Size** | Azure virtual machine (VM) size to use for the workers. By default, the heap memory for all worker process is set between 1024 MiB and a maximum of a quarter of the VM memory, depending on the number of MATLAB workers on the VM. See https://learn.microsoft.com/azure/virtual-machines/sizes for a list of VMs. |
| **Use Spot Instances For Worker Nodes** | Option indicating whether to enable Azure Spot Virtual Machines for worker nodes. For more information, refer to the FAQ section in the deployment README. |
| **Database Volume Size** | Size in GB of the volume to use for the database file. All job and task information, including input and output data, is stored on this volume and so it must have enough capacity to store the expected amount of data. If set to 0, no volume is created and the root volume of the instance is used for the database. |
| **Shared Persisted Storage** | Size in GiB of the persisted storage to mount across the cluster. The storage has a minimum capacity of 100 GiB and can expand to 100 TiB. If set to a value less than 100, no persisted storage is created. |
| **Virtual Network Resource ID** | (Optional) Resource ID of an existing virtual network to deploy your cluster into. You can find this under the Properties of your virtual network. If left empty, a new virtual network with a default subnet is created. |
| **Subnet Name** | (Optional) Name of an existing subnet within your chosen virtual network to deploy your cluster into. Required if a Virtual Network Resource ID is specified. |
| **Client Connectivity** | Configures how MATLAB clients connect to the cluster. Public: All cluster nodes are public. MATLAB clients connect to them over the internet. Private: All cluster nodes are private. To use this option, client networks must have an existing connection to Azure. Proxy: Cluster nodes are private; a standalone Public VM is deployed in the cluster VNET that forwards traffic from MATLAB clients to the cluster and vice-versa. Requires MATLAB R2026a or later. For details, see https://github.com/mathworks-ref-arch/matlab-parallel-server-on-azure-lin/tree/master/releases/R2026a#configure-client-connectivity |
| **Client IP Address List** | A list of comma separated IP address ranges that can be used to access the cluster (and Proxy VM, if enabled). These must be valid IP CIDR ranges of the form x.x.x.x/x. Use the value \<your_client_ip_address>/32 to restrict access to only your computer. Must not be empty when client connectivity is set to Public or Proxy. |
| **Custom DNS Search Suffix** | (Optional) If deploying in an existing virtual network with a custom DNS setup, enter the DNS search suffix to use, for example corp.mycompany.internal. This enables headnode and workers to identify themselves using full DNS names of the form: \<computer_name>.corp.mycompany.internal. Ensure that the cluster nodes are auto-registered with the DNS service to allow name resolution. If left empty, head node and worker nodes will use their Private IPv4 addresses for communication. |
| **Admin Username** | Admin username for the cluster. To avoid any deployment errors, check the list of [disallowed values](https://docs.microsoft.com/en-us/rest/api/compute/virtual-machines/create-or-update?tabs=HTTP#osprofile) for adminUsername. |
| **Admin Password** | Choose the password for the admin user of the cluster. This password and the chosen admin username are required to log in into any instance in the cluster using ssh. For the deployment to succeed, your password must meet Azure's password requirements. See [Password requirements when creating a VM](https://docs.microsoft.com/en-us/azure/virtual-machines/linux/faq?WT.mc_id=Portal-fx#what-are-the-password-requirements-when-creating-a-vm-) for information on the password requirements. |
| **License Server** | License manager for MATLAB in the form port@hostname. If not specified, online licensing is used. Otherwise, the license manager must be accessible from the specified virtual network and subnets. |
| **MJS Security Level** | Security level for the cluster. Level 0: Any user can access any jobs and tasks. Level 1: Accessing other users' jobs and tasks issues a warning. However, all users can still perform all actions. Level 2: Users must enter a password to access their jobs and tasks. The job owner can grant access to other users. |
| **Enable Autoscaling** | Flag indicating whether instance autoscaling is enabled. For more information about autoscaling, see https://github.com/mathworks-ref-arch/matlab-parallel-server-on-azure-lin#use-autoscaling. |
| **Automatically Terminate Cluster** | Option to autoterminate the cluster after a few hours or when idle. When the cluster is terminated, all worker nodes are deleted and the headnode is deallocated. Select 'Never' to disable auto-termination now but you can enable it later. Select 'Disable auto-termination' to fully disable this feature or if you do not have the permissions to create and assign roles in your subscription. For more information, see [Automatically terminate the MATLAB Parallel Server cluster](https://github.com/mathworks-ref-arch/matlab-parallel-server-on-azure-lin#automatically-terminate-the-matlab-parallel-server-cluster). |
| **MJS Scheduling Algorithm** | Scheduling algorithm for the job manager. 'standard' spreads communicating jobs across as few worker machines as possible to reduce communication overheads and fills in unused spaces on worker machines with independent jobs. Suitable for good behavior for a wide range of uses including autoscaling. 'loadBalancing' distributes load evenly across the cluster to give as many resources as possible to running jobs and tasks when the cluster is underutilized. |
| **Optional User Command** | Provide an optional inline shell command to run on machine launch. For example, to set an environment variable CLOUD=AZURE, use this command excluding the angle brackets: \<echo -e "export CLOUD=AZURE" &#124; sudo tee -a /etc/profile.d/setenvvar.sh>. To run an external script, use this command excluding the angle brackets: \<wget -O /tmp/my-script.sh "https://example.com/script.sh" && bash /tmp/my-script.sh>. Find the logs at '/var/log/mathworks/user-data.log' and '/var/log/mathworks/startup.log'. |
| **Cluster Log Level** | Log level controls the amount of detail in the generated logs, ranging from 'Off' (no logging aside from essential system messages) to 'Highest' (full debug mode). To diagnose any cluster issues with support engineers, increase the log level. Log levels above 'Medium' can reduce performance. |
| **Image ID** | Optional Resource ID of a custom managed image in the target region. To use a prebuilt MathWorks image instead, leave this field empty. If you customize the build, for example by removing or modifying the included scripts, this can make the image incompatible with the provided ARM template. To ensure compatibility, modify the ARM template or image accordingly. |


**NOTE**: If you are using the network license manager, the port and hostname of the network license manager must be reachable from the MATLAB Parallel Server&trade; virtual machines (VMs). Deploying into a subnet within the same virtual network as the network license manager is a best practice.

2. Click the **Review + create** button to review the Azure Marketplace terms and conditions.

3. Click the **Create** button.

When you click the **Create** button, the resources are created using Azure template deployments. Template deployment can take several minutes.

# Step 3. Connect to Your Cluster From MATLAB

1. Clicking **Create** opens the Deployment Details page, where you can monitor the progress of your deployment. Wait for the message **Your deployment is complete**.
2. Go to your resource group, and select the Storage Account with a name prefixed by **mwstorage**. The screen must look similar to the example shown in Figure 1.

    ![Resource Group On Completion](../../img/Deployment_Complete_Select_Storage.png)

    *Figure 1: Resource Group On Completion*

3. Under **Data Storage** on the left panel, click **File shares** and select the file share named "shared".
4. Click **Browse** on the left panel, then open the "cluster" folder.
5. Download the file, `<NAME>.mlsettings`, where `NAME` is the name of your MATLAB Job Scheduler.
6. Open MATLAB.
7. In the Parallel drop-down menu in the MATLAB toolstrip select **Create and Manage Clusters**.
8. Click **Import**.
9. Select the downloaded profile and click **Open**.
10. Click **Set as Default**.
11. (Optional) Validate your cluster by clicking the **Validate** button.

After you set the cloud cluster as default, the next time you run a parallel language command (such as `parfor`, `spmd`, `parfeval` or `batch`), MATLAB connects to the cluster. The first time you connect, you are prompted for your MathWorks&reg; account login. The first time you run a task on a worker, it takes several minutes for the worker MATLAB to start. This delay is due to provisioning the instance disk. This is a one-time operation, and subsequent tasks begin faster.

Your cluster is now ready to use. 

**NOTE**: Use the profile and client IP address range to control access to your cloud resources. Anyone with this file can connect to your resources from a machine within the specified IP address range and run jobs on it.

Your cluster remains running after you close MATLAB.

## Delete Your Cloud Resources
You can remove the resource group and all associated resources when you are done with them. Note that you cannot recover resources once they are deleted. After you delete the cloud resources, you cannot use the downloaded profile again or any data stored in the persisted file share.
1. Log in to the Azure Portal.
2. Select the resource group containing your resources.
3. Select the "Delete resource group" icon to destroy all resources deployed in this group.
4. You are prompted to enter the name of the resource group to confirm the deletion.

    ![Resource Group Delete](../../img/Resource_Group_Delete.png)

# Additional Information

## Configure Client Connectivity

Use the `clientConnectivity` parameter to control how MATLAB clients reach the cluster. Choose one of three values:

- `Public` (default): Allocates a public IPv4 address to every cluster node. MATLAB clients connect to the cluster over public internet.
- `Private`: Keeps all cluster nodes private. Cluster nodes use their private IPv4 addresses to communicate with each other and MATLAB clients. 
- `Proxy`: Creates a public virtual machine (Ubuntu&reg;, Standard B2als_v2) in the cluster virtual network to run a [SOCKS5 proxy server](https://www.mathworks.com/help/matlab-parallel-server/configure-socks5-proxy-for-matlab-job-scheduler.html). Other cluster nodes are private. MATLAB clients connect to the cluster over the public internet using the proxy VM. This VM forwards encrypted MATLAB traffic to and from the private cluster nodes and does not run any MATLAB workloads.

If you select the `Proxy` option, your cluster incurs additional costs for these resources:
- The proxy VM compute (`Standard_B2als_v2` by default).
- A Standard SKU static public IP address.
- A StandardSSD_LRS managed OS disk (30 GiB).

To use a different virtual machine size for the Proxy VM, edit the `proxyVMSize` variable in the ARM template before deploying. For current pricing in your region, see the [Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/).


> [!Note]
> You can use the `Proxy` option only for MATLAB R2026a and later releases.

Ensure to meet the following requirements before deploying the cluster:

### Client Access

For `Private` client connectivity, specify the private IPv4 addresses of the MATLAB client(s) that will access the cluster using the `clientIPAddressList` parameter. This accepts a comma-separated list of IPv4 addresses or CIDR ranges. **Example:** `10.0.1.0/24,10.0.2.50`. You can leave this parameter empty if the MATLAB clients are in the same (or peered) virtual network as the cluster. If the MATLAB Client is in your on-premises network, ensure that your on-premises network has an existing connection to Azure.

For `Public` or `Proxy` client connectivity, specify the public IPs of the client(s) that need to use the cluster. No on-premises to Azure connectivity required.

### Outbound Internet Access

The head node and worker nodes require outbound internet access for:
- **Online licensing**: Access to `*.mathworks.com` for MATLAB Parallel Server licensing.
- **[Autoscaling](#use-autoscaling) and [auto-termination](#automatically-terminate-the-matlab-parallel-server-cluster)**: Access to `management.azure.com` for managing cluster nodes.
- **Cluster storage account**: Access to the storage account created during deployment to upload the cluster profile and other required files.

When the template creates a new virtual network, the `defaultOutboundAccess` [property](https://learn.microsoft.com/en-us/azure/virtual-network/ip-services/default-outbound-access) is set to `true` for the default subnet, enabling outbound internet connectivity. If you convert the newly created subnet to a [private subnet](https://learn.microsoft.com/azure/virtual-network/ip-services/default-outbound-access#how-to-configure-private-subnets), you must provision an explicit outbound connectivity method (e.g. NAT Gateway) to allow internet access for the cluster.

If you are using an existing virtual network instead, ensure that it is configured to allow outbound internet access for the head node and worker nodes.  

### Azure Firewall Configuration

If your virtual network uses Azure Firewall to control outbound traffic, ensure that the following FQDNs are white-listed:

| FQDN | Purpose |
|------|---------|
| `login.microsoftonline.com` | Azure managed identity authentication |
| `management.azure.com` | Azure Resource Manager API calls (for autoscaling and auto-termination) |
| `*.blob.core.windows.net` | Azure Blob Storage access |
| `*.file.core.windows.net` | Azure File Storage access |
| `*.mathworks.com` | MATLAB online licensing (if applicable) |

See: https://learn.microsoft.com/en-us/azure/firewall/tutorial-firewall-deploy-portal for more information on configuring Azure Firewall rules.

### DNS Resolution

To use a custom DNS server instead of Azure-provided DNS in the Virtual Network containing the cluster, set the `customDNSSearchSuffix` parameter to your domain's DNS search suffix. If this parameter is left empty, the instances use Private IP addresses instead of hostnames for communication. For MATLAB R2022b and older releases, see the [Private Client Connectivity Support for MATLAB Releases R2022b and Older](#private-client-connectivity-support-for-matlab-releases-r2022b-and-older) section for additional configuration steps.

**Example:** With `customDNSSearchSuffix` parameter set to `mycorp.internal.com`, worker nodes will communicate with each other and MATLAB Clients using FQDNs of the form `<computer_name>.mycorp.internal.com`.

> [!WARNING]
> Worker registration with the head node and job submissions fail if you do not configure DNS resolution correctly.
> Before deploying the cluster:
> - Test DNS resolution in your virtual network
> - Ensure the private DNS zone linked to the virtual network is configured to automatically register DNS A records for new virtual machines
> 
> For more information, see: [Configure DNS name resolution for Azure virtual networks](https://learn.microsoft.com/azure/virtual-network/virtual-networks-name-resolution-for-vms-and-role-instances?tabs=redhat#name-resolution-that-uses-your-own-dns-server)

### Private Client Connectivity Support for MATLAB Releases R2022b and Older

MATLAB R2022b and older releases do not support the usage of private IP addresses for cluster communication. For these releases, we use the [computer names](https://learn.microsoft.com/en-us/azure/virtual-network/virtual-networks-viewing-and-modifying-hostnames#azure-portal) of the head node and worker nodes for inter-cluster and client-cluster communication, unless a `customDNSSearchSuffix` is configured.

When the `customDNSSearchSuffix` parameter is empty, the cluster uses short hostnames (e.g., `parallelserver-headnode`) that are not resolvable outside its own network. Your client configuration depends on its location.
- **MATLAB Client in the Same Virtual Network**: No extra configuration is needed. The MATLAB client can resolve the cluster's short hostnames using Azure's default DNS.
- **MATLAB Client in a Peered Virtual Network**: You must enable name resolution across the networks so that the MATLAB client can resolve hostnames of the cluster nodes. This can be done using Azure Private Zones:
    1.  Create an [Azure Private DNS zone](https://learn.microsoft.com/en-us/azure/dns/private-dns-privatednszone).
    2.  [Link the zone to both the cluster's and the client's virtual networks](https://learn.microsoft.com/en-us/azure/dns/private-dns-getstarted-portal#link-the-virtual-network), ensuring auto-registration is enabled.
    3.  Set the `customDNSSearchSuffix` parameter to the name of your private DNS zone.

## Ports Configuration

When you deploy a cluster, the template creates network security groups (NSGs) and opens these ports. In all client connectivity modes, inbound access is restricted to the addresses you provide in the `clientIPAddressList` parameter.

### Cluster Nodes

When you set `clientConnectivity` to `Public` or `Private`, the template opens these ports on the cluster NSG for incoming traffic.

| Ports | Direction | Description |
| -------------- | --------- | ----------- |
| TCP 27350 to 27358 + 4*N | Inbound | For connecting to the job manager on the cluster headnode and to the worker nodes for parallel pools. MATLAB Job Scheduler reserves `7 + 2*J + 4*N` consecutive ports starting at the base port 27350, where J is the number of job managers and N is the number of workers on a host. For one job manager and up to N workers per node (N is the maximum number of workers on any single node across the entire cluster), this range is from ports 27350 to 27358 + 4*N. |
| TCP 22 | Inbound | SSH access to the cluster nodes. |

*Table 1: Cluster node port configuration*

### Proxy Virtual Machine (VM)

When you set `clientConnectivity` to `Proxy`, the template creates two network security groups: one for the proxy VM and one for the cluster nodes. The cluster NSG allows inbound traffic from within the virtual network only. The proxy VM NSG is configured with these ports for the client IP addresses you provide.

| Ports | Direction | Description |
| -------------- | --------- | ----------- |
| TCP 1080 | Inbound | For MATLAB clients to connect to the SOCKS5 proxy. The proxy forwards this traffic to the private cluster nodes. |
| TCP 22 | Inbound | SSH access to the proxy VM. By default, the proxy VM uses the same login credentials as the cluster nodes. |

*Table 2: Proxy VM port configuration*

## Use Autoscaling

To optimize the number of virtual machines running MATLAB workers, enable autoscaling by setting `Enable Autoscaling` to `Yes` when you deploy the template. Autoscaling is optional and is disabled by default.

When autoscaling is disabled, the Virtual Machine Scale Set (VMSS) deploys `Num Worker Nodes` instances. To change the number of worker nodes, use the Azure Portal.

If you enable autoscaling, the capacity of the VMSS is regulated by the number of workers needed by the cluster. The number of virtual machines is initially set to `Num Worker Nodes`. It then fluctuates between `Min` and `Max Worker Nodes`. To change these limits after deployment, use the Azure Portal and modify the tags on the VMSS. To change the amount of time for which idle nodes are preserved, adjust the value of the tag `mwWorkerIdleTimeoutMinutes`. Do not use the "manual scale" option to change the instance count, as doing so can lead to the unsafe termination of MATLAB workers.

Ensure that the `Max Worker Nodes` parameter is within your Azure subscription quotas for the specific instance type. To learn about setting quotas, see [Azure subscription and service limits, quotas, and constraints](https://learn.microsoft.com/azure/azure-resource-manager/management/azure-subscription-service-limits).

To disable autoscaling after the deployment, redeploy the template with autoscaling disabled.

## Automatically Terminate the MATLAB Parallel Server Cluster

Use the `Automatically Terminate Cluster` parameter while deploying the resource group to manage costs efficiently. You can choose one of these options:

* `Never` (default): No auto-termination but can be enabled after deployment.
* `When cluster is idle`: Terminates the cluster when it is idle for about 10 minutes (30 minutes at startup).
* `After x hours`: Terminates the cluster after 'x' hours (where `x` is between 1 and 24).
* `Disable auto-termination`: No auto-termination. Use this option to fully disable this feature or if you do not have the permissions to create and assign roles in your subscription.

When the cluster is auto-terminated, the head node virtual machine (and the SOCKS5 Proxy VM, if enabled) is deallocated and all worker virtual machines are deleted. To use the cluster again, restart the head node (and the SOCKS5 Proxy VM, if enabled).

To modify the termination policy after deploying the resource group, edit the value of the tag `mw-autoshutdown` that is attached to the head node. Set the value of the tag to either `never`, `on_idle`, or `After x hours`, where x must be an integer between 1 and 24.

> Note: Both autoscaling and auto-termination features are run in the head node, and use Azure Resource Manager API calls to manage the cluster. Ensure that the head node can access Azure Resource Management endpoints as listed in see [Azure Firewall Configuration](#azure-firewall-configuration). 

## Cluster File System and Storage

### Cluster Shared Storage

* **Persisted Storage:** Set to 100 or greater to premount shared storage at /shared/persisted. The storage is shared across worker machines and persists between cluster runs, so you can use it to retain data for subsequent runs. Capacity ranges from 100 GiB to 100 TiB. By default, no persisted storage is created. For more information about storage performance and throughput, see [Provisioning method](https://learn.microsoft.com/azure/storage/files/understanding-billing#provisioned-v1-model).

* **Temporary Storage:** The cluster also has temporary storage that is mounted at `/shared/tmp`. This folder is shared among worker machines and is not retained between cluster runs. Use it to store temporary and intermediate data that must be visible or accessible from multiple worker machines.

### Local Machine Storage

* **Ephemeral Storage:** This type of storage is by default available on all instances of the cluster. Each ephemeral storage is mounted at `/mnt`. The available storage space depends on the ephemeral storage available on the selected machine instance type.


## MATLAB Job Scheduler Configuration

By default, MATLAB Job Scheduler (MJS) is configured to manage a wide range of cluster uses.

To change the MJS configuration for advanced use cases, replace the default `mjs_def` file with your own file using the template parameter `OptionalUserCommand`. Doing so overwrites all MJS startup parameters, except for *DEFAULT_JOB_MANAGER_NAME*, *HOSTNAME*, and *SHARED_SECRET_FILE*. For more information about the MJS startup parameters and to edit them, see [Define MATLAB Job Scheduler Startup Parameters](https://www.mathworks.com/help/matlab-parallel-server/define-startup-parameters.html).
For example, to retrieve and use your edited `mjs_def` from a storage service (such as Azure Blob Storage), set `OptionalUserCommand` to the following:
```
wget --output-document=/usr/local/matlab/toolbox/parallel/bin/mjs_def.sh https://<your_storage_account>.blob.core.windows.net/<container_name>/mjs_def.sh && rm -f /opt/mathworks/startup/*_edit-mjs-def.sh
```

## Troubleshooting
If your resource group fails to deploy, check the **Deployments** section of the resource group. This section indicates which resource deployments failed and allows you to navigate to the error message.

If the resource group deployed successfully but you are unable to validate the cluster, check the logs on the instances to diagnose the error. The logs are output to /var/log on the instance nodes; the files of interest are cloud-init.log, cloud-init-output.log and all the logs under /var/log/mjs and /var/log/mathworks.

If your cluster is unable to create new workers, you encounter scaling errors. To troubleshoot these issues, see [Resolve Scaling Issues in the Cloud](https://www.mathworks.com/help/matlab-parallel-server/resolve-scaling-issues-in-the-cloud.html).

----

Copyright 2018-2026 The MathWorks, Inc.

----