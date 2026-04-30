# Host Your Own VPN (100% Free on AWS)

Sick of paying $10/month for a commercial VPN that logs your data and throttles your speeds? Same here.

This repo contains a dead-simple, automated script that spins up your own highly-secure, private WireGuard VPN on AWS. The best part? Because we use an AWS `t2.micro` instance, it runs entirely on the **AWS Free Tier**, meaning it costs literally $0.

You own the server, you own the keys, and nobody is logging your traffic.

## 🚀 Features
- **100% Automated Infrastructure:** One script handles all the AWS annoying stuff (VPCs, Security Groups, EC2 provisioning).
- **Permanent IP:** Automatically assigns an Elastic IP, so your VPN address never changes even if you restart the server.
- **WireGuard Powered:** Uses the modern WireGuard protocol instead of legacy OpenVPN for way faster speeds and lower battery drain.

## 🛠️ Prerequisites
1. An AWS Account.
2. The [AWS CLI](https://aws.amazon.com/cli/) installed and configured on your machine (`aws configure`).

## 📖 How to Use It

### Step 1: Spin up the Server
Clone this repo, make the script executable, and run it. It takes about 2 minutes to provision everything.

```bash
chmod +x aws-wireguard-setup.sh
./aws-wireguard-setup.sh
```

When it finishes, it will spit out an SSH command. Wait about 60 seconds for the server to fully boot up, and then run that SSH command to log into your new server.

### Step 2: Install WireGuard
Once you are logged into your Ubuntu server via SSH, run this awesome open-source installer script to install WireGuard:

```bash
curl -O https://raw.githubusercontent.com/angristan/wireguard-install/master/wireguard-install.sh
chmod +x wireguard-install.sh
sudo ./wireguard-install.sh
```

**⚠️ CRITICAL TIP:** The installer will ask you a bunch of questions. You can just press `Enter` for almost all of them, BUT when it asks for the **Public IPv4 address**, make absolutely sure you type in your **Elastic IP** (the one the setup script printed out). Do not let it use the internal `172.x.x.x` IP! 

When it asks for a "Client name", type something like `macbook` or `iphone`.

### Step 3: Connect!
The script will generate a configuration file (e.g. `wg0-client-macbook.conf`) right in your home folder.

1. Type `exit` to leave the server.
2. Download the file to your computer:
```bash
scp -i ~/.ssh/my-vpn-key.pem ubuntu@YOUR_ELASTIC_IP:/home/ubuntu/wg0-client-macbook.conf ~/Desktop/
```
3. Download the official **WireGuard app** from the Mac App Store (or iOS/Android store).
4. Click "Import tunnel from file" and select the file you just downloaded.
5. Hit **Activate**.

Boom. You are now securely browsing the internet through your own private cloud server. 

## 🏎️ Note on Speeds
Because this runs on the AWS Free Tier, AWS physically caps the network card of the `t2.micro` at roughly ~100 Mbps. This is more than fast enough for 4K streaming and daily browsing. If you want gigabit speeds, simply change the `INSTANCE_TYPE` variable in the script to `t3.medium` or `c5.large` (but note that AWS *will* charge you for those!).
