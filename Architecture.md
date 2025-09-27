# Architektura modułu tfm-ovh-dns-zone

Ten dokument opisuje **strukturę plików modułu**, przepływ danych oraz uzasadnia zastosowane rozwiązania (np. `for_each`, locals, walidacje).

---

## Struktura plików

- **`version.tf`** – kontrola wersji Terraform i providera.
- **`variables.tf`** – interfejs modułu: definicje zmiennych wejściowych + walidacje.
- **`locals.tf`** – adapter: normalizacja danych wejściowych (np. mapy serwerów nazw do listy).
- **`main.tf`** – silnik modułu: tworzenie rekordów DNS (`ovh_domain_zone_record`) i ewentualnie serwerów nazw domeny (`ovh_domain_name_servers`).

---

## version.tf – wersje i provider

Wymusza stabilne środowisko:

```hcl
terraform {
  required_providers {
    ovh = {
      source  = "ovh/ovh"
      version = "2.7.0"
    }
  }
  required_version = ">= 1.3"
}
```

- Unikasz problemów z różnymi wersjami providera.
- W CI/CD zawsze masz powtarzalne zachowanie.

---

## variables.tf – interfejs modułu

Definiuje dane wejściowe użytkownika:

- **`zone`** *(string, wymagane)* – nazwa strefy (np. `example.com`).
- **`records`** *(lista obiektów, domyślnie `[]`)* – rekordy DNS w HCL.
- **`records_jsonencoded`** *(string, opcjonalne)* – rekordy przekazane jako JSON (`jsonencode([...])`).
- **`domain_name_servers`** *(map(string), opcjonalne)* – mapa `host => glue IP`.

Walidacje:

- Klucze mapy (`host`) muszą być FQDN (np. `ns1.example.com`).
- Wartości (IP) muszą być `""`, `null`, IPv4 lub IPv6.

Dzięki temu błędy są łapane już przy `terraform validate`.

---

## locals.tf – normalizacja

Adapter, który upraszcza dalsze przetwarzanie:

```hcl
locals {
  servers_map = coalesce(var.domain_name_servers, {})
  server_list = [
    for host, ip in local.servers_map : {
      host = host
      ip   = ip == "" ? null : ip
    }
  ]
}
```

- `null` → `{}` (brak serwerów nazw).
- `""` → `null` (brak glue IP).

Efekt: lista `{host, ip}` gotowa do iteracji.

---

## main.tf – silnik

### 1. Rekordy DNS

```hcl
locals {
  records    = concat(var.records, try(jsondecode(var.records_jsonencoded), []))
  recordsets = {
    for rs in local.records :
      "${rs.subdomain}-${rs.fieldtype}-${try(rs.priority, 0)}" => rs
  }
}
```

- Scala rekordy HCL + JSON.
- Buduje mapę z kluczem `{subdomain}-{fieldtype}-{priority|0}`.

**Dlaczego?**
- Stabilne identyfikatory → przewidywalne `for_each`.
- Możliwość wielu TXT/MX dla tego samego `subdomain`.

```hcl
resource "ovh_domain_zone_record" "this" {
  for_each  = local.recordsets

  zone      = var.zone
  subdomain = each.value.subdomain
  fieldtype = each.value.fieldtype
  target    = each.value.target
  ttl       = each.value.ttl
}
```

**Dlaczego `for_each`?**
- Każdy rekord to osobny zasób.
- Stabilne adresy (`ovh_domain_zone_record.this["www-A-1"]` itd.).
- Zmiana jednego wpisu nie powoduje rekreacji reszty.

---

### 2. Serwery nazw domeny

```hcl
resource "ovh_domain_name_servers" "this" {
  count  = length(local.server_list) > 0 ? 1 : 0
  domain = var.zone

  dynamic "server" {
    for_each = local.server_list
    content {
      host = server.value.host
      ip   = server.value.ip
    }
  }
}
```

- Tworzy zasób **tylko jeśli** podałeś serwery (`count`).
- Dynamiczny blok iteruje po liście `{host, ip}`.
- `ip = null` → brak glue (poprawne dla zewnętrznych NS).

---

## Jak to się łączy

1. **Użytkownik** podaje dane w module (`zone`, `records`, `records_jsonencoded`, `domain_name_servers`).
2. **variables.tf** – waliduje dane, ustawia domyślne.
3. **locals.tf** – normalizuje dane (mapa → lista, `""` → `null`).
4. **main.tf** – tworzy zasoby:
   - rekordy strefy (`ovh_domain_zone_record` z `for_each`),
   - opcjonalnie serwery nazw domeny (`ovh_domain_name_servers`).
5. **version.tf** – pilnuje spójności środowiska.

---

## Dlaczego ta architektura?

- **Separacja logiki:**
  - variables = interfejs,
  - locals = adapter,
  - main = silnik,
  - version = bezpieczeństwo wersji.
- **for_each + mapa** = stabilne i przewidywalne ID zasobów.
- **Walidacje** = mniej błędów runtime.
- **Normalizacja glue** = brak przypadkowych zmian przy pustych IP.

---

## Podsumowanie

Moduł jest zaprojektowany tak, by:

- bezpiecznie scalać rekordy z różnych źródeł (HCL i JSON),
- unikać duplikatów i „flappingu” stanu,
- opcjonalnie kontrolować serwery nazw domeny,
- być w pełni deterministycznym (dzięki stabilnym kluczom i kontroli wersji).

