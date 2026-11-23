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
    ip_cidr_range = "10.1.1.0/24"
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
}

resource "google_compute_firewall" "vpc_demo_allow_ssh_icmp" {
    name    = "vpc-demo-allow-ssh-icmp"
    network = google_compute_network.vpc_demo.id

    allow {
        protocol = "tcp"
        ports    = ["22"]
    }

    source_ranges = ["0.0.0.0/0"]
}

