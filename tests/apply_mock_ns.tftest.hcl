mock_provider "ovh" {}

run "apply_mock_ns" {
  command = apply

  variables {
    zone = "example.com"
    domain_name_servers = {
      "dns10.ovh.net" = ""
      "ns10.ovh.net"  = ""
    }
    records = []
  }

  # 1) Dokładnie jedna instancja zasobu NS
  assert {
    condition     = length([for x in ovh_domain_name_servers.this : x.id]) == 1
    error_message = "Nie powstał zasób ovh_domain_name_servers.this (oczekiwano 1)."
  }

  # 2) Wyciągamy listę hostów z jedynej instancji; atrybut bywa różny (host/name/hostname)
  assert {
    condition = (
      length(
        compact([
          for s in ovh_domain_name_servers.this[0].servers :
          coalesce(
            try(s.host, null),
            try(s.name, null),
            try(s.hostname, null),
            ""
          )
        ])
      ) == 2
    )
    error_message = "Zasób NS nie ma oczekiwanych 2 serwerów."
  }

  # 3) Sprawdzamy, że to konkretne hosty
  assert {
    condition = alltrue([
      contains(
        compact([
          for s in ovh_domain_name_servers.this[0].servers :
          coalesce(try(s.host, null), try(s.name, null), try(s.hostname, null), "")
        ]),
        "dns10.ovh.net"
      ),
      contains(
        compact([
          for s in ovh_domain_name_servers.this[0].servers :
          coalesce(try(s.host, null), try(s.name, null), try(s.hostname, null), "")
        ]),
        "ns10.ovh.net"
      )
    ])
    error_message = "Lista serwerów nazw nie zawiera oczekiwanych hostów."
  }
}
