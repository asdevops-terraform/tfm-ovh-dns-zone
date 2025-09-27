variable "zone" {
  description = "Nazwa strfy DNS, dla której będą tworzone rekordy"
  type        = string
}

variable "records" {
  description = "Lista obiektów dla poszczegolnych rekordów w strefie DNS"
  type        = any
  default     = []
}

variable "records_jsonencoded" {
  description = "Mapa rekordów w formacie JSON jako string jsonencoded"
  type        = string
  default     = null
}

variable "domain_name_servers" {
  description = <<-EOT
    Mapa serwerów nazw: klucz = host FQDN (np. ns1.example.com),
    wartość = IP (opcjonalnie; IPv4 lub IPv6). Użyj null lub "" jeśli brak glue.
    Dozwolone: pusta mapa albo null (wtedy zasób nie powstanie).

    Przykład:
    servers = {
      "ns1.example.com" = null                 # bez glue
      "ns2.example.com" = "192.0.2.20"         # IPv4
      "ns3.example.com" = "2001:db8::20"       # IPv6
    }
  EOT
  type        = map(string)
  default     = {}
  nullable    = true

  # --- FQDN hosta (klucz mapy) ---
  validation {
    condition = alltrue([
      for h in keys(coalesce(var.domain_name_servers, {})) : (
        # normalizacja: lowercase, trim spacji i usunięcie końcowej kropki
        length(trimsuffix(trimspace(h), ".")) > 0 &&
        length(trimsuffix(trimspace(h), ".")) <= 253 &&
        length(regexall(
          "^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z]{2,63}$",
          lower(trimsuffix(trimspace(h), "."))
        )) > 0
      )
    ])
    error_message = "Każdy klucz w 'domain_name_servers' musi być poprawnym FQDN (np. ns1.example.com lub ns1.example.com.)."
  }

  # --- IP (wartość mapy) ---
  validation {
    condition = alltrue([
      for ip in values(coalesce(var.domain_name_servers, {})) :
      ip == null || trimspace(ip) == "" ||
      can(cidrhost("${trimspace(ip)}/32", 0)) || # IPv4
      can(cidrhost("${trimspace(ip)}/128", 0))   # IPv6
    ])
    error_message = "Wartość w 'domain_name_servers' musi być pusta (null/\"\") lub poprawnym adresem IPv4/IPv6."
  }
}
