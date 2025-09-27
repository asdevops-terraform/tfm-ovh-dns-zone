# Przykłady użycia modułu tfm-ovh-dns-zone

Poniżej znajdują się dodatkowe przykłady pokazujące różne sposoby przekazywania rekordów DNS do modułu.

---

## 1. Rekordy wprost przez `locals`

```hcl
locals {
  dns_records = [
    {
      fieldtype = "A"
      subdomain = ""
      target    = "203.0.113.10"
      ttl       = 0
    },
    {
      fieldtype = "A"
      subdomain = "www"
      target    = "203.0.113.11"
      ttl       = 0
    },
    {
      fieldtype = "TXT"
      subdomain = ""
      target    = "\"v=spf1 include:_spf.google.com -all\""
      ttl       = 0
    }
  ]
}

module "zone_example_com" {
  source = "bitbucket.org/helppointit/tfm-ovh-dns-zone"

  zone    = "example.com"
  records = local.dns_records

  domain_name_servers = {
    "ns10.ovh.net"  = ""
    "dns10.ovh.net" = ""
  }
}
```

---

## 2. Rekordy przekazywane przez zmienną

`variables.tf`
```hcl
variable "dns_records" {
  type = list(object({
    fieldtype = string
    subdomain = string
    target    = string
    ttl       = number
  }))
  default = []
}
```

`terraform.tfvars`
```hcl
dns_records = [
  {
    fieldtype = "A"
    subdomain = ""
    target    = "203.0.113.20"
    ttl       = 0
  },
  {
    fieldtype = "CNAME"
    subdomain = "ftp"
    target    = "example.com."
    ttl       = 3600
  }
]
```

`main.tf`
```hcl
module "zone_example_com" {
  source = "bitbucket.org/helppointit/tfm-ovh-dns-zone"

  zone    = "example.com"
  records = var.dns_records
}
```

---

## 3. Mieszanie obu podejść (`records` + `records_jsonencoded`)

```hcl
locals {
  static_records = [
    {
      fieldtype = "A"
      subdomain = ""
      target    = "203.0.113.50"
      ttl       = 0
    }
  ]
}

variable "dynamic_records" {
  default = jsonencode([
    {
      fieldtype = "TXT"
      subdomain = ""
      target    = "\"google-site-verification=XYZ123\""
      ttl       = 0
    }
  ])
}

module "zone_example_com" {
  source = "bitbucket.org/helppointit/tfm-ovh-dns-zone"

  zone                = "example.com"
  records             = local.static_records
  records_jsonencoded = var.dynamic_records
}
```

---

Dzięki temu możesz łatwo:
- definiować rekordy lokalnie (`locals`),
- utrzymywać je jako zmienne (`variables.tf` + `terraform.tfvars`),
- lub łączyć oba podejścia.
