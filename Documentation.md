<!-- BEGIN_TF_DOCS -->
## Requirements

The following requirements are needed by this module:

- <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) (>= 1.3)

- <a name="requirement_ovh"></a> [ovh](#requirement\_ovh) (2.7.0)

## Providers

The following providers are used by this module:

- <a name="provider_ovh"></a> [ovh](#provider\_ovh) (2.7.0)

## Modules

No modules.

## Resources

The following resources are used by this module:

- [ovh_domain_name_servers.this](https://registry.terraform.io/providers/ovh/ovh/2.7.0/docs/resources/domain_name_servers) (resource)
- [ovh_domain_zone_record.this](https://registry.terraform.io/providers/ovh/ovh/2.7.0/docs/resources/domain_zone_record) (resource)

## Required Inputs

The following input variables are required:

### <a name="input_zone"></a> [zone](#input\_zone)

Description: Nazwa strfy DNS, dla której będą tworzone rekordy

Type: `string`

## Optional Inputs

The following input variables are optional (have default values):

### <a name="input_domain_name_servers"></a> [domain\_name\_servers](#input\_domain\_name\_servers)

Description: Mapa serwerów nazw: klucz = host FQDN (np. ns1.example.com),  
wartość = IP (opcjonalnie; IPv4 lub IPv6). Użyj null lub "" jeśli brak glue.  
Dozwolone: pusta mapa albo null (wtedy zasób nie powstanie).

Przykład:  
servers = {
  "ns1.example.com" = null                 # bez glue
  "ns2.example.com" = "192.0.2.20"         # IPv4
  "ns3.example.com" = "2001:db8::20"       # IPv6
}

Type: `map(string)`

Default: `{}`

### <a name="input_records"></a> [records](#input\_records)

Description: Lista obiektów dla poszczegolnych rekordów w strefie DNS

Type: `any`

Default: `[]`

### <a name="input_records_jsonencoded"></a> [records\_jsonencoded](#input\_records\_jsonencoded)

Description: Mapa rekordów w formacie JSON jako string jsonencoded

Type: `string`

Default: `null`

## Outputs

No outputs.
<!-- END_TF_DOCS -->