locals {
  servers_map = coalesce(var.domain_name_servers, {})

  # Normalizacja: puste stringi → null, by pominąć 'ip' gdy brak glue.
  server_list = [
    for host, ip in local.servers_map : {
      host = host
      ip   = ip == "" ? null : ip
    }
  ]
}
