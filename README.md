# tfm-ovh-dns-zone — moduł Terraform dla strefy DNS w OVH

Moduł upraszcza zarządzanie rekordami DNS oraz serwerami nazw (NS) dla stref w OVH.  
Obsługuje zarówno **listę rekordów** przekazywaną wprost, jak i **listę zakodowaną jako JSON (jsonencode)**. Dodatkowo umożliwia **deklaratywne ustawienie serwerów nazw** (wraz z opcjonalnym glue IP), z bezpieczną walidacją i „no-op”, gdy nie podasz żadnych serwerów.

## Wymagania

- Terraform **>= 1.3**  
- Provider **ovh/ovh = 2.7.0**  
  (wymuszane w module w `version.tf`)

## Dostawcy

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

## Jak to działa (wysoki poziom)

1. **Rekordy DNS**:
   - Możesz przekazać rekordy na dwa sposoby:
     - `records` – lista obiektów HCL (domyślnie `[]`)
     - `records_jsonencoded` – string zawierający `jsonencode([...])`
   - Moduł **scala** obie listy: `locals.records = concat(var.records, jsondecode(var.records_jsonencoded) lub [])`.
   - Następnie buduje mapę `recordsets` z kluczem w formie:
     **`{subdomain}-{fieldtype}-{priority|0}`**. Dzięki temu unikamy duplikatów; jeśli dasz dwa rekordy z tym samym kluczem, **ostatni wygrywa**.
   - Dla każdego wpisu tworzy `ovh_domain_zone_record` z polami: `zone`, `subdomain`, `fieldtype`, `target`, `ttl`.

   > Uwaga: w OVH **priorytet MX** jest częścią `target` (np. `"10 mx.example.com."`), dlatego atrybut `priority` służy tutaj jedynie do zbudowania **klucza unikalności** w module.

2. **Serwery nazw (NS)**:
   - Opcjonalna zmienna `domain_name_servers` typu `map(string)` o schemacie **`{ "nsX.example.com" = "GLUE_IP" }`**.
   - Pusty string (`""`) oznacza **brak glue IP** i jest normalizowany do `null`, co powoduje pominięcie atrybutu `ip`.
   - Jeśli mapa jest pusta lub `null`, moduł **nie tworzy** zasobu serwerów nazw (licznik `count = 0`). Gdy mapa nie jest pusta — tworzy jeden zasób `ovh_domain_name_servers` i wypełnia blok `servers` dynamicznie.

## Zmienne

| Nazwa | Typ | Domyślna wartość | Wymagana | Opis |
|------|-----|-------------------|----------|------|
| `zone` | `string` | — | **tak** | Nazwa strefy DNS (np. `example.com`). |
| `records` | `any` (lista obiektów) | `[]` | nie | Lista rekordów w HCL. Każdy element powinien zawierać co najmniej: `fieldtype`, `subdomain`, `target`, `ttl`. |
| `records_jsonencoded` | `string` (JSON) | `null` | nie | JSON-owa lista rekordów (np. `jsonencode([...])`). Łączona z `records`. |
| `domain_name_servers` | `map(string)` | `null` | nie | Mapa **host ⇒ glue IP**. Klucze muszą być poprawnymi FQDN (z kropką końcową dozwoloną). Wartość może być `""`, `null`, IPv4 lub IPv6. Pusta mapa ⇒ brak modyfikacji NS. |

### Walidacje (skrót)

- **`domain_name_servers` – klucze (hosty)**: muszą być poprawnymi FQDN (np. `ns1.example.com` lub `ns1.example.com.`).
- **`domain_name_servers` – wartości (IP)**: dozwolone `null`, `""`, **IPv4** lub **IPv6**. Inne wartości są odrzucane.
- Inne walidacje (np. dla rekordów) stosuj zgodnie z wymaganiami providera `ovh_domain_zone_record`:
  - `fieldtype` (np. `A`, `AAAA`, `CNAME`, `MX`, `NS`, `TXT`, `SRV`, itp.),
  - `target` (dla **MX** podaj z priorytetem na początku, np. `"10 mx1.example.com."`),
  - `subdomain` (np. `www`, `@` jako `""` dla rekordu w apex),
  - `ttl` (0 = domyślny w OVH).

## Wyjścia (outputs)

Moduł nie definiuje wyjść (`outputs`). Jeśli potrzebujesz wyeksponować np. listę rekordów, możesz dodać własne `output` w kodzie root.

## Przykłady użycia

### 1) Minimalny przykład — rekord A i NS (bez glue)

```hcl
module "zone_example_com" {
  source = "bitbucket.org/helppointit/tfm-ovh-dns-zone"

  zone = "example.com"

  domain_name_servers = {
    "ns10.ovh.net" = ""
    "dns10.ovh.net" = ""
  }

  records = [
    {
      fieldtype = "A"
      subdomain = ""
      target    = "203.0.113.10"
      ttl       = 0
    },
  ]
}
```

### 2) Przekazywanie rekordów JSON-em (łączy się z `records`)

```hcl
module "zone_example_com" {
  source = "bitbucket.org/helppointit/tfm-ovh-dns-zone"

  zone = "example.com"

  records_jsonencoded = jsonencode([
    {
      fieldtype = "A"
      subdomain = "www"
      target    = "203.0.113.10"
      ttl       = 0
    },
    {
      fieldtype = "CNAME"
      subdomain = "ftp"
      target    = "example.com."
      ttl       = 3600
    },
    {
      fieldtype = "MX"
      subdomain = ""
      target    = "10 mx1.example.com."
      ttl       = 300
    },
    {
      fieldtype = "TXT"
      subdomain = ""
      target    = ""v=spf1 include:_spf.google.com -all""
      ttl       = 0
    },
  ])
}
```

### 3) Przykład pełny — **na podstawie Twojego użycia `asdevops.cloud`**

```hcl
module "zone_asdevops_cloud" {
  source = "bitbucket.org/helppointit/tfm-ovh-dns-zone"

  zone = "asdevops.cloud"

  # Domanin name servers
  domain_name_servers = {
    "ns10.ovh.net"  = ""
    "dns10.ovh.net" = ""
  }

  # DNS Records
  records_jsonencoded = jsonencode([
    {
      fieldtype = "NS",
      subdomain = "",
      target    = "dns10.ovh.net.",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    },
    {
      fieldtype = "NS",
      subdomain = "",
      target    = "ns10.ovh.net.",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 2
    },
    {
      fieldtype = "A",
      subdomain = "",
      target    = "213.186.33.5",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    },
    {
      fieldtype = "A",
      subdomain = "www",
      target    = "213.186.33.5",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    },
    {
      fieldtype = "CNAME",
      subdomain = "ftp",
      target    = "asdevops.cloud.",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    },
    {
      fieldtype = "TXT",
      subdomain = "",
      target    = ""1|www.asdevops.cloud"",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    },
    {
      fieldtype = "TXT",
      subdomain = "www",
      target    = ""3|welcome"",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    },
    {
      fieldtype = "TXT",
      subdomain = "",
      target    = ""google-site-verification=pJTuu9n45anQw-ESwTELjuQMIw04B84Wq6P-P1zdXhE"",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 3
    },
    {
      fieldtype = "CNAME",
      subdomain = "4mjfcrvqbnr2",
      target    = "gv-ayfc5ohfeeb6fi.dv.googlehosted.com.",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    },
    {
      fieldtype = "TXT",
      subdomain = "",
      target    = ""v=spf1 include:_spf.google.com -all"",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 2
    },
    {
      fieldtype = "TXT",
      subdomain = "_dmarc",
      target    = ""v=DMARC1; p=quarantine; rua=mailto:dmarc@asdevops.cloud; pct=100; adkim=s; aspf=s"",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    },
    {
      fieldtype = "MX",
      subdomain = "",
      target    = "1 smtp.google.com.",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    },
    {
      fieldtype = "TXT",
      subdomain = "google._domainkey",
      target    = ""v=DKIM1; k=rsa; p=MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAqgkgivnAf+906FdaflgY7Fef1NVQ9U4RWo3PPWXlImPYXC56me2J8479dnW3UJfZ298h5sQRc5sOpK0vN5lMmiI5XSPHECDO7WDOZBNuQ8QJTS9P3+Khwzl8dwpsIG9bX78SDrcVIly/eo8Exp25o0Scn8mm/ZHmCjTcZG4aqa6NTh3vMJAborJhaOBFtWKakksE/HXP91jpFZJFuylo1vxWc4PoWVYohLFj2/x0BeD8j/f9QpQgjvNGtMXfYTcCqgJ+y1P25BkO2ZW64yA654vs0Zm6pyAe4HB3XsZtv5QYvSixUloTFVyzkNrws/CG4zuzp3Siky+Twje/kj24PwIDAQAB"",
      ttl       = 0,
      zone      = "asdevops.cloud",
      priority  = 1
    }
  ])
}

# (opcjonalnie) import istniejących serwerów nazw
import {
  to = module.zone_asdevops_cloud.ovh_domain_name_servers.this[0]
  id = "asdevops.cloud"
}
```

## Format obiektów rekordu

Każdy obiekt (w `records` albo w zdekodowanym `records_jsonencoded`) powinien mieć pola:

- `fieldtype` – typ rekordu (`A`, `AAAA`, `CNAME`, `MX`, `NS`, `TXT`, ...)
- `subdomain` – np. `www` lub `""` (apex/pusty)
- `target` – wartość różna w zależności od typu:
  - **A/AAAA:** adres IP (`"203.0.113.10"`)
  - **CNAME:** FQDN z kropką (`"example.com."`)
  - **MX:** **z priorytetem** na początku, np. `"10 mx1.example.com."`
  - **TXT:** ujęte w cudzysłowy JSON, np. `""v=spf1 include:_spf.google.com -all""`
  - **NS:** nazwa serwera (`"ns10.ovh.net."`)
- `ttl` – `0` oznacza domyślny TTL w OVH.

> **Priorytet** (np. dla MX) **nie jest odrębnym argumentem zasobu** — w OVH jest częścią `target`. W module używasz opcjonalnego pola `priority` jedynie do **rozróżnienia/unikalności** przy scalaniu list.

## Serwery nazw — szczegóły

- Zmienna `domain_name_servers` to mapa: **`{ host_fqdn => glue_ip }`**.
- Walidacje:
  - Klucze muszą być FQDN (z kropką końcową dozwoloną).
  - Wartości: `null`, `""`, IPv4 lub IPv6.
- Normalizacja: `""` ⇒ `null` (brak glue IP).
- Jeżeli mapa jest pusta/`null` ⇒ moduł **nie modyfikuje** serwerów nazw (brak zasobu).
- Jeżeli mapa niepusta ⇒ tworzony jest **jeden** zasób `ovh_domain_name_servers` z dynamicznymi blokami `servers`.

### Przykłady

```hcl
# Tylko hosty (bez glue)
domain_name_servers = {
  "dns10.ovh.net" = ""
  "ns10.ovh.net"  = ""
}

# Hosty z glue (IPv4/IPv6)
domain_name_servers = {
  "ns1.example.com" = "192.0.2.53"
  "ns2.example.com" = "2001:db8::53"
}
```

## Import istniejących zasobów

Jeśli w OVH są już ustawione serwery nazw dla strefy, możesz je **zaimportować** do stanu:

```bash
terraform import 'module.zone_asdevops_cloud.ovh_domain_name_servers.this[0]' 'asdevops.cloud'
```

> Dla rekordów `ovh_domain_zone_record` import odbywa się per‑rekord (ID zależy od typu/subdomain/target). Najprościej odzwierciedlić istniejące wpisy w `records` i pozwolić Terraformowi je „przejąć” przy `apply` (lub importować pojedynczo, jeśli to konieczne).

## Najlepsze praktyki

- Zawsze używaj **kropki końcowej** w FQDN dla `CNAME`/`MX`/`NS`/`SRV` (`"example.com."`).
- Używaj `ttl = 0`, aby korzystać z domyślnego TTL OVH, chyba że potrzebujesz innego.
- Unikaj kolizji kluczy (`{subdomain}-{fieldtype}-{priority}`) — jeżeli chcesz mieć kilka rekordów TXT w apex, rozróżnij je różnymi wartościami `priority` (np. 1, 2, 3), mimo że `priority` nie jest wysyłany do OVH.
- Przy przenosinach domeny możesz najpierw **zaimportować** serwery nazw i stopniowo odwzorowywać rekordy.

## Zmiany a stan

- Gdy `domain_name_servers` zmieni się z pustej na niepustą (lub odwrotnie), zasób `ovh_domain_name_servers` zostanie odpowiednio utworzony/usunięty.
- Zmiany w rekordach są rozpoznawane przez porównanie mapy `recordsets` – klucze muszą być **stabilne**.

---

**Licencja / Autorstwo:** Help Point IT  
**Kontakt:** @piotr.s.koska
