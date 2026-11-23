output "vcp_demo_vm_ip" {
  description = "Internal IP of vpc-demo-instance-1 (vpc-demo-cloud)"
  value       = google_compute_instance.app_vm.network_interface[0].network_ip
}