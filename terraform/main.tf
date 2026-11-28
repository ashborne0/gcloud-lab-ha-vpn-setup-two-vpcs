terraform {
  required_version = ">= 1.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
    project = var.project
    region  = var.region
}


# -----------------------------------------------------------------------------
# VPC - vpc-demo 
# -----------------------------------------------------------------------------

resource "google_compute_network" "vpc_demo" {
    name                    = "vpc-demo"
    auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "vpc_demo_subnet1" {
    name          = "vpc-demo-subnet1"
    ip_cidr_range = "10.1.1.0/24"
    region        = "us-central1"
    network       = google_compute_network.vpc_demo.id
}

resource "google_compute_subnetwork" "vpc_demo_subnet2" {
    name          = "vpc-demo-subnet2"
    ip_cidr_range = "10.2.1.0/24"
    region        = "us-central1"
    network       = google_compute_network.vpc_demo.id
}

# -----------------------------------------------------------------------------
# Firewall - VPC-DEMO
# -----------------------------------------------------------------------------
resource "google_compute_firewall" "vpc_demo_allow_internal" {
  name    = "vpc-demo-allow-internal"
  network = google_compute_network.vpc_demo.id

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = ["10.0.0.0/8"]

  # Traffic FROM VMs with "a" -> TO VMs with "b"
  source_tags = [""]
  target_tags = [""]
}

resource "google_compute_firewall" "vpc_demo_allow_ssh_icmp" {
    name    = "vpc-demo-allow-ssh-icmp"
    network = google_compute_network.vpc_demo.id

    allow {
        protocol = "tcp"
        ports    = ["22"]
    }

    allow {
        protocol = "icmp"
    }

    source_ranges = ["0.0.0.0/0"]
    
    # Traffic FROM VMs with "a" -> TO VMs with "b"
    source_tags = [""]
    target_tags = [""]
}

# -----------------------------------------------------------------------------
# VM - VPC-DEMO Instance 1
# -----------------------------------------------------------------------------

resource "google_compute_instance" "vpc_demo_instance1" {
    name         = "vpc-demo-instance1" 
    machine_type = "e2-medium"
    zone         = var.zone

    boot_disk {
        initialize_params {
            image = "debian-cloud/debian-12"
        }
    }

    network_interface {
        network    = google_compute_network.vpc_demo.id
        subnetwork = google_compute_network.vpc_demo_subnet1.id
    }

    metadata_startup_script = file("${path.module}/../scripts/startup-app.sh")

    // Optional
    tags = [""]
}

# -----------------------------------------------------------------------------
# VM - VPC-DEMO Instance 2
# -----------------------------------------------------------------------------

resource "google_compute_instance" "vpc_demo_instance2" {
    name         = "vpc-demo-instance2" 
    machine_type = "e2-medium"
    zone         = var.zone

    boot_disk {
        initialize_params {
            image = "debian-cloud/debian-12"
        }
    }

    network_interface {
        network    = google_compute_network.vpc_demo.id
        subnetwork = google_compute_network.vpc_demo_subnet2.id
    }

    metadata_startup_script = file("${path.module}/../scripts/startup-app.sh")


    // Optional
    tags = [""]
}


# -----------------------------------------------------------------------------
# VPC - on-prem
# -----------------------------------------------------------------------------

resource "google_compute_network" "on_prem" {
    name                    = "on-prem"
    auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "on_prem_subnet1" {
    name          = "on-prem-subnet1"
    ip_cidr_range = "192.168.1.0/24"
    region        = "us-central1"
    network       = google_compute_network.on_prem.id
}

# -----------------------------------------------------------------------------
# Firewall - ON-PREM
# -----------------------------------------------------------------------------
resource "google_compute_firewall" "on_prem_allow_internal" {
  name    = "on-prem-allow-internal"
  network = google_compute_network.on_prem.id

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = ["10.0.0.0/8"]

  # Traffic FROM VMs with "a" -> TO VMs with "b"
  source_tags = [""]
  target_tags = [""]
}

resource "google_compute_firewall" "on_prem_allow_ssh_icmp" {
    name    = "on-prem-allow-ssh-icmp"
    network = google_compute_network.on_prem.id

    allow {
        protocol = "tcp"
        ports    = ["22"]
    }

    allow {
        protocol = "icmp"
    }

    source_ranges = ["0.0.0.0/0"]
    
    # Traffic FROM VMs with "a" -> TO VMs with "b"
    source_tags = [""]
    target_tags = [""]
}

# -----------------------------------------------------------------------------
# VM - ON-PREM Instance 1
# -----------------------------------------------------------------------------

resource "google_compute_instance" "on_prem_instance1" {
    name         = "on-prem-instance1" 
    machine_type = "e2-medium"
    zone         = var.zone

    boot_disk {
        initialize_params {
            image = "debian-cloud/debian-12"
        }
    }

    network_interface {
        network    = google_compute_network.on_prem.id
        subnetwork = google_compute_network.on_prem_subnet1.id
    }

    metadata_startup_script = file("${path.module}/../scripts/startup-app.sh")


    // Optional
    tags = [""]
}

# -----------------------------------------------------------------------------
# HA-VPN - VPC-DEMO
# -----------------------------------------------------------------------------

// VPN-GATEWAYS
resource "google_compute_ha_vpn_gateway" "vpc_demo_vpn_gw1" {
    name    = "vpc-demo-vpn-gw1"
    network = google_compute_network.vpc_demo.id
    region  = var.region
}

// VPN-ROUTERS
resource "google_compute_router" "vpc_demo_router1" {
    name    = "vpc-demo-router1"
    region  = var.region
    network = google_compute_network.vpc_demo.id

    bgp {
        asn = 65001
    }
}

// VPN-TUNNELS
resource "google_compute_vpn_tunnel" "vpn_demo_tunnel0" {
    name                  = "vpc-demo-tunnel0"
    region                = var.region
    vpn_gateway           = google_compute_ha_vpn_gateway.vpc_demo_vpn_gw1.id
    peer_gcp_gateway      = google_compute_ha_vpn_gateway.on_prem_vpn_gw1.id
    vpn_gateway_interface = 0
    shared_secret         = var.shared_secret
    router                = google_compute_router.vpc_demo_router1.id
    ike_version           = 2
}

resource "google_compute_vpn_tunnel" "vpn_demo_tunnel1" {
    name                  = "vpc-demo-tunnel1"
    region                = var.region
    vpn_gateway           = google_compute_ha_vpn_gateway.vpc_demo_vpn_gw1.id
    peer_gcp_gateway      = google_compute_ha_vpn_gateway.on_prem_vpn_gw1.id
    vpn_gateway_interface = 1
    shared_secret         = var.shared_secret
    router                = google_compute_router.vpc_demo_router1.id
    ike_version           = 2
}

// VPN-ROUTER-INTERFACE
resource "google_compute_router_interface" "if_tunnel0_to_on_prem" {
    name        = "if-tunnel0-to-on-prem"
    router      = google_compute_router.vpc_demo_router1.name
    region      = var.region
    ip_range    = "169.254.0.1/30"
    vpn_tunnel  = google_compute_vpn_tunnel.vpn_demo_tunnel0.name
}

resource "google_compute_router_interface" "if_tunnel1_to_on_prem" {
    name        = "if-tunnel1-to-on-prem"
    router      = google_compute_router.vpc_demo_router1.name
    region      = var.region
    ip_range    = "169.254.1.1/30"
    vpn_tunnel  = google_compute_vpn_tunnel.vpn_demo_tunnel1.name
}


// VPN-ROUTER-BGP_PEER
resource "google_compute_router_peer" "bgp_on_prem_tunnel0" {
    name            = "bgp-on-prem-tunnel0"
    router          = google_compute_router.vpc_demo_router1.name
    region          = var.region
    interface       = google_compute_router_interface.if_tunnel0_to_on_prem.na
    peer_ip_address = 169.254.0.2
    peer_asn        = 65002
}

resource "google_compute_router_peer" "bgp_on_prem_tunnel1" {
    name            = "bgp-on-prem-tunnel1"
    router          = google_compute_router.vpc_demo_router1.name
    region          = var.region
    interface       = google_compute_router_interface.if_tunnel0_to_on_prem.na
    peer_ip_address = 169.254.1.2
    peer_asn        = 65002
}


# -----------------------------------------------------------------------------
# HA-VPN - ON-PREM
# -----------------------------------------------------------------------------

// VPN-GATEWAYS
resource "google_compute_ha_vpn_gateway" "on_prem_vpn_gw1" {
    name    = "on-prem-vpn-gw1"
    network = google_compute_network.on_prem.id
    region  = var.region
}

// VPN-ROUTERS
resource "google_compute_router" "on_prem_router1" {
    name    = "on-prem-router1"
    region  = var.region
    network = google_compute_network.on_prem.id

    bgp {
        asn = 65001
    }
}

// VPN-TUNNELS
resource "google_compute_vpn_tunnel" "on_prem_tunnel0" {
    name                  = "on-prem-tunnel0"
    region                = var.region
    vpn_gateway           = google_compute_ha_vpn_gateway.on_prem_vpn_gw1.id
    peer_gcp_gateway      = google_compute_ha_vpn_gateway.vpc_demo_vpn_gw1.id
    vpn_gateway_interface = 0
    shared_secret         = var.shared_secret
    router                = google_compute_router.on_prem_router1.id
    ike_version           = 2
}

resource "google_compute_vpn_tunnel" "on_prem_tunnel1" {
    name                  = "on-prem-tunnel1"
    region                = var.region
    vpn_gateway           = google_compute_ha_vpn_gateway.on_prem_vpn_gw1.id
    peer_gcp_gateway      = google_compute_ha_vpn_gateway.vpc_demo_vpn_gw1.id
    vpn_gateway_interface = 1
    shared_secret         = var.shared_secret
    router                = google_compute_router.on_prem_router1.id
    ike_version           = 2
}