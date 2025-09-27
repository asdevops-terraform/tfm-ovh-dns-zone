# Scenariusz: APPLY (mock) – rekordy
# - Mockujemy providera OVH (bez prawdziwych wywołań).
# - Sprawdzamy liczbę rekordów i obecność TXT w apex.

mock_provider "ovh" {}

# (Opcjonalnie można wymusić stabilne ID rekordu, ale nie jest to konieczne)
# override_resource {
#   target = ovh_domain_zone_record.this
#   values = {
#     id = "mocked-record-id"
#   }
# }

run "apply_mock_records" {
  command = apply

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
        fieldtype = "TXT"
        subdomain = ""
        target    = "\"google-site-verification=XYZ123\""
        ttl       = 0
      }
    ]
    # records_jsonencoded niepotrzebne w tym scenariuszu
  }

  # W stanie powinny być 2 rekordy
  assert {
    condition     = length([for r in ovh_domain_zone_record.this : r.id]) == 2
    error_message = "Apply (mock) nie utworzył 2 rekordów DNS w stanie."
  }

  # Istnienie TXT w apex ("")
  assert {
    condition = anytrue([
      for r in ovh_domain_zone_record.this :
      (r.subdomain == "" && r.fieldtype == "TXT")
    ])
    error_message = "Brak rekordu TXT w apex (\"\")."
  }
}
