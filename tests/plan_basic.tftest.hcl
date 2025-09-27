# Scenariusz: PLAN
# - Mockujemy providera, a wartości generujemy już na etapie planu.
# - Sprawdzamy, że powstaną 3 rekordy oraz że istnieje CNAME dla subdomeny "ftp".

mock_provider "ovh" {
  # Dzięki temu wartości będą znane już w planie
  override_during = plan
}

run "plan_basic_records" {
  command = plan

  variables {
    zone = "example.com"
    records = [
      {
        fieldtype = "A"
        subdomain = ""
        target    = "203.0.113.10"
        ttl       = 0
      },
      {
        fieldtype = "CNAME"
        subdomain = "ftp"
        target    = "example.com."
        ttl       = 3600
      }
    ]

    # Łączymy wejścia HCL + JSON (jak w module)
    records_jsonencoded = jsonencode([
      {
        fieldtype = "TXT"
        subdomain = ""
        target    = "\"v=spf1 include:_spf.google.com -all\""
        ttl       = 0
      }
    ])
  }

  # Liczba planowanych instancji rekordu DNS (połączenie records + records_jsonencoded)
  assert {
    condition     = length([for r in ovh_domain_zone_record.this : r.id]) == 3
    error_message = "Plan nie zawiera oczekiwanej liczby rekordów DNS (3)."
  }

  # Czy będzie CNAME dla ftp?
  assert {
    condition = anytrue([
      for r in ovh_domain_zone_record.this :
      (r.subdomain == "ftp" && r.fieldtype == "CNAME")
    ])
    error_message = "Brak planowanego rekordu CNAME dla subdomain=ftp."
  }
}
