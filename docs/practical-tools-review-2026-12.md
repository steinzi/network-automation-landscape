# A network operator’s field guide to automation tools

*December 2026*

A BGP table can have four active rows and only two established peers. A configuration diff can flag a harmless change in VLAN order while hiding a consequential change in ACL order. Both are questions an operator can answer from saved files. Start with the three recipes below, or use the tables to find a tool by the job at hand. Each tool name opens its Explore card. The last column links to the upstream documentation or implementation behind the example.

## Three recipes with known results

### Count peers in a SuzieQ snapshot with DuckDB

Save the [leaf01 Parquet fixture](https://raw.githubusercontent.com/netenglabs/suzieq/3d3856db2d252766ccdd2eb4688ed2d7404bcbca/tests/data/parquet/bgp/sqvers=2.0/namespace=dual-bgp/hostname=leaf01/d2b5edfee5ed44e58fde0e0bbb8d1cc9.parquet) as `leaf01.parquet`. It contains one device, VRF and timestamp, with one active row per peer and address family. Run the SQL in DuckDB from the directory containing the file. [DuckDB Parquet reader](https://duckdb.org/docs/2.0/data/parquet/overview.html)

```sql
SELECT peer, state,
       string_agg(afi || '/' || safi, ', ' ORDER BY afi, safi) AS families
FROM read_parquet('leaf01.parquet')
WHERE active
GROUP BY peer, state
ORDER BY peer;
```

The fixture yields two established peers, `swp1` and `swp2`. Each appears with both IPv4 unicast and IPv6 unicast. For a fleet, select the snapshot time first and include namespace, hostname and VRF in the grouping key so that repeated peer names stay distinct.

### Summarize an MRT update file with BGPKIT Parser and DuckDB

Save the [raw BGPKIT fixture](https://raw.githubusercontent.com/bgpkit/bgpkit-parser/v0.25.0/examples/local_only/updates.bz2) as `updates.bz2`. Export one JSON record per BGP element, then run the SQL in the same directory. This exercise uses a saved file and requires no collector account. [BGPKIT Parser](https://bgpkit.com/tools/parser) · [DuckDB JSON reader](https://duckdb.org/docs/stable/data/json/loading_json)

```sh
bgpkit-parser --format json updates.bz2 > elements.ndjson
```

```sql
SELECT count(*) AS elements,
       count(DISTINCT prefix) AS prefixes,
       count(*) FILTER (WHERE type = 'ANNOUNCE') AS announcements,
       count(*) FILTER (WHERE type = 'WITHDRAW') AS withdrawals
FROM read_json_auto('elements.ndjson');
```

The file contains 268 elements across 36 prefixes, with 159 announcements and 109 withdrawals. These are observations at the collector that wrote this file. To investigate a particular prefix, keep the peer and time visible when comparing it with another collector. The BGPKIT DuckDB extension can also read an MRT file directly. [Native integration](https://bgpkit.com/duckdb/)

### Turn a saved DNS answer into CSV with jc, jq and Miller

Save the following synthetic `dig` response as `dig-answer.txt`. The command beneath it extracts the fields needed for a ticket while retaining a row for each answer. [jc dig parser](https://kellyjonbrazil.github.io/jc/docs/parsers/dig.html) · [Miller field selection](https://miller.readthedocs.io/en/latest/reference-verbs/#cut)

```text
;; Got answer:
;; ->>HEADER<<- opcode: QUERY, status: NOERROR, id: 42
;; flags: qr aa rd; QUERY: 1, ANSWER: 2, AUTHORITY: 0, ADDITIONAL: 0

;; QUESTION SECTION:
;edge.example.          IN      ANY

;; ANSWER SECTION:
edge.example.   300     IN      A       192.0.2.10
edge.example.   300     IN      AAAA    2001:db8::10
```

```sh
jc --dig < dig-answer.txt | jq -c '.[].answer[]' | mlr --ijsonl --ocsv cut -o -f name,type,ttl,data
```

Expect two data rows for `edge.example.`, one for each address family, both with a TTL of 300 seconds.

## Work with saved data, change inputs and secrets

| Explore card | When to use it | Upstream evidence |
|---|---|---|
| [DuckDB](https://steinzi.com/network-automation-landscape/?item=automation-tooling--data-processing-tools--duckdb) | Join a Parquet BGP snapshot with a CSV inventory, or count distinct peers without loading a shared database. | [Query Parquet](https://duckdb.org/docs/2.0/data/parquet/overview.html) |
| [jd](https://steinzi.com/network-automation-landscape/?item=automation-tooling--data-processing-tools--jd) | Compare two structured configurations. Treat allowed VLANs as a set at one path and preserve sequence at the ACL path so rule reordering appears in the diff. | [Path-specific comparison](https://github.com/josephburnett/jd#pathoptions-targeted-comparison-options) |
| [jc](https://steinzi.com/network-automation-landscape/?item=automation-tooling--data-processing-tools--jc) | Turn saved output from a supported command such as `dig` into records a script can read. Choose the parser matching the command that produced the file. | [dig parser](https://kellyjonbrazil.github.io/jc/docs/parsers/dig.html) |
| [Miller](https://steinzi.com/network-automation-landscape/?item=automation-tooling--data-processing-tools--miller) | Join circuit CSVs on their normalized circuit IDs or emit just the fields a ticket needs. The command-line executable is `mlr`. | [Worked examples](https://miller.readthedocs.io/en/latest/10min/) |
| [VisiData](https://steinzi.com/network-automation-landscape/?item=automation-tooling--data-processing-tools--visidata) | Interactively join a carrier spreadsheet with internal circuit inventory and inspect the unmatched rows in the terminal. | [Joining sheets](https://www.visidata.org/docs/join/) |
| [ClickHouse](https://steinzi.com/network-automation-landscape/?item=automation-tooling--data-processing-tools--clickhouse) | Give several engineers a shared query service for flow history. Decide which fields and sample rates to retain before aggregating traffic. | [Akvorado flow architecture](https://github.com/akvorado/akvorado) · [Network analytics implementation](https://blog.cloudflare.com/building-network-analytics-v2/) |
| [Datasette](https://steinzi.com/network-automation-landscape/?item=reporting-insights--business-intelligence--datasette) | Give the incident team a searchable SQLite inventory snapshot with a JSON API. Set the permissions for the people who should see it. | [JSON API](https://docs.datasette.io/en/stable/json_api.html) · [Permissions](https://docs.datasette.io/en/stable/authentication.html) |
| [check-jsonschema](https://steinzi.com/network-automation-landscape/?item=automation-tooling--configuration-and-api-validation--check-jsonschema) | Catch an unknown topology key before starting Containerlab by validating the YAML against the schema for the deployed version. | [CLI](https://check-jsonschema.readthedocs.io/en/latest/usage.html) · [Containerlab schema](https://github.com/srl-labs/containerlab/blob/v0.83.0/schemas/clab.schema.json) |
| [Hurl](https://steinzi.com/network-automation-landscape/?item=automation-tooling--configuration-and-api-validation--hurl) | Commit expected HTTP responses alongside an inventory integration. Assert a named inventory object appears exactly once, including when the endpoint returns HTTP 200. | [Response assertions](https://hurl.dev/docs/asserting-response.html) |
| [CUE](https://steinzi.com/network-automation-landscape/?item=automation-tooling--configuration-and-api-validation--cue) | Apply a shared constraint across inventory files, such as checking that a VLAN field falls within the team's allocation range. | [Validating data](https://cuelang.org/docs/tour/basics/validation/) |
| [Conftest](https://steinzi.com/network-automation-landscape/?item=automation-tooling--configuration-and-api-validation--conftest) | Apply a team policy to structured change input. For example, test that explicitly designated eBGP neighbors use different local and peer ASNs. | [Policy and test workflow](https://www.conftest.dev/) |
| [Yangson](https://steinzi.com/network-automation-landscape/?item=python-eco-system--software-libraries--yangson) | Validate a JSON instance against the YANG modules, features and content type used by the target deployment. | [Validation examples](https://yangson.labs.nic.cz/quickstart.html) |
| [netaddr](https://steinzi.com/network-automation-landscape/?item=python-eco-system--software-libraries--netaddr) | Subtract assigned prefixes from an address pool and list the remaining CIDRs. Retain routing attributes separately when building route policy. | [Working with IP sets](https://netaddr.readthedocs.io/en/latest/tutorial_03.html) |
| [SOPS](https://steinzi.com/network-automation-landscape/?item=security--secrets-and-configuration-privacy--sops) | Keep encrypted host or group variables in Git and let an authorized Ansible run decrypt them. Define recipients for the inventory being managed. | [SOPS](https://getsops.io/docs/) · [Ansible integration](https://docs.ansible.com/projects/ansible/latest/collections/community/sops/sops_vars.html) |

## Design topology and check physical connections

| Explore card | When to use it | Upstream evidence |
|---|---|---|
| [NetGraph](https://steinzi.com/network-automation-landscape/?item=network-state--topology-and-physical-design--netgraph) | Remove a link from a capacity model and compare maximum flow before and after. To predict routed demand, supply a routing model and traffic assumptions. The Python package is `ngraph` from networmix. | [Capacity and routing models](https://networmix.github.io/NetGraph/concepts/) |
| [NetworkX](https://steinzi.com/network-automation-landscape/?item=network-state--topology-and-physical-design--networkx) | Find bridges in an undirected circuit graph, meaning links whose loss disconnects part of the graph. Shared ducts affect the result only if the model represents them. | [Bridge algorithm](https://networkx.org/documentation/stable/reference/algorithms/generated/networkx.algorithms.bridges.bridges.html) |
| [WireViz](https://steinzi.com/network-automation-landscape/?item=network-state--topology-and-physical-design--wireviz) | Review a console cable's connector pin mapping in YAML, then generate the drawing and parts list used to build it. | [Cable documentation and examples](https://github.com/wireviz/WireViz/blob/master/docs/README.md) |
| [lldpd](https://steinzi.com/network-automation-landscape/?item=network-state--network-discovery-assurance--lldpd) | Compare the switch and port advertised to a host with the planned rack cabling. Read neighbors using `lldpcli` and choose the stable `json0` output shape for a script. | [Neighbor discovery and output formats](https://lldpd.github.io/usage.html) |

## Run network services

### DNS and DHCP

| Explore card | When to use it | Upstream evidence |
|---|---|---|
| [ISC Kea](https://steinzi.com/network-automation-landscape/?item=network-services--dns-and-dhcp--isc-kea) | Reconcile a DHCP host reservation with approved inventory. Confirm the subnet, client identifier, host commands hook and host database before issuing reservation commands. | [Reservation API](https://kea.readthedocs.io/en/stable/api.html#reservation-add) |
| [PowerDNS Authoritative Server](https://steinzi.com/network-automation-landscape/?item=network-services--dns-and-dhcp--powerdns-authoritative-server) | Write the A or AAAA record set for an assigned management address through the zone API. Scope replacement to the intended owner name and record type. | [Zone and record-set API](https://docs.powerdns.com/authoritative/http-api/zone.html) |
| [ExternalDNS](https://steinzi.com/network-automation-landscape/?item=network-services--dns-and-dhcp--externaldns) | Publish names for Kubernetes Services or Ingresses using a DNS provider. Give clusters that share a zone distinct TXT owner IDs. | [TXT record ownership](https://kubernetes-sigs.github.io/external-dns/latest/docs/registry/txt/) |
| [Zonemaster](https://steinzi.com/network-automation-landscape/?item=network-services--dns-and-dhcp--zonemaster) | Check a proposed delegation before changing the parent. Supply the candidate nameservers and glue, and make sure the proposed servers already answer. | [Testing an undelegated domain](https://doc.zonemaster.net/latest/using/cli.html) |

### Routing and peering

| Explore card | When to use it | Upstream evidence |
|---|---|---|
| [ARouteServer](https://steinzi.com/network-automation-landscape/?item=network-services--routing-and-peering--arouteserver) | Compile IXP peer inputs into a BIRD or OpenBGPD configuration and test expected advertisements with containerized BGP clients before onboarding a member. | [Route server configuration](https://arouteserver.readthedocs.io/en/latest/) · [Live tests](https://arouteserver.readthedocs.io/en/latest/LIVETESTS.html) |
| [IRRd](https://steinzi.com/network-automation-landscape/?item=network-services--routing-and-peering--irrd) | Resolve an AS-set recursively through GraphQL and compare the registered prefixes with a proposed import filter. The selected registries supply the declared policy. | [GraphQL queries](https://irrd.readthedocs.io/en/stable/users/queries/graphql/) |
| [Krill](https://steinzi.com/network-automation-landscape/?item=network-services--routing-and-peering--krill) | Review a proposed Route Origin Authorization for delegated RPKI resources and compare it with observed announcements before authorizing an origin. | [ROA management and analysis](https://krill.docs.nlnetlabs.nl/en/stable/manage-roas.html) |
| [GoBGP](https://steinzi.com/network-automation-landscape/?item=network-services--routing-and-peering--gobgp) | Advertise a known lab prefix from a cooperating peer using its gRPC API and observe the result of an import policy. | [gRPC client example](https://github.com/osrg/gobgp/blob/master/docs/sources/grpc-client.md) |
| [BGPKIT Parser](https://steinzi.com/network-automation-landscape/?item=network-services--routing-and-peering--bgpkit-parser) | Extract announcements and withdrawals from an MRT collector file by peer, prefix or time. Keep the collector identity with the exported observations. | [Parser](https://bgpkit.com/tools/parser) · [DuckDB integration](https://bgpkit.com/duckdb/) |

### Cloud reachability

| Explore card | When to use it | Upstream evidence |
|---|---|---|
| [AWS Reachability Analyzer](https://steinzi.com/network-automation-landscape/?item=network-services--cloud-reachability--aws-reachability-analyzer) | Trace a supported VPC path through configuration to find a blocking component. The analysis models forwarding without sending packets. | [How the analysis works](https://docs.aws.amazon.com/vpc/latest/reachability/how-reachability-analyzer-works.html) |
| [Google Cloud Connectivity Tests](https://steinzi.com/network-automation-landscape/?item=network-services--cloud-reachability--google-cloud-connectivity-tests) | Examine how supported VPC, VPN or VLAN-attachment configuration would forward traffic. Some paths also support live data-plane diagnostics. | [Connectivity Tests overview](https://docs.cloud.google.com/network-intelligence-center/docs/connectivity-tests/concepts/overview) |
| [Azure Network Watcher](https://steinzi.com/network-automation-landscape/?item=network-services--cloud-reachability--azure-network-watcher) | Investigate which next hop Azure selects from a VM toward a destination and which route table supplied that choice. | [Next hop](https://learn.microsoft.com/en-us/azure/network-watcher/next-hop-overview) |

## Measure paths and investigate incidents

| Explore card | When to use it | Upstream evidence |
|---|---|---|
| [Wireshark](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--packet-and-flow-analysis--wireshark) | Use TShark to export DNS names, response codes and timings from a saved capture. Interpret timing in light of the packets the capture point observed. | [TShark CLI](https://www.wireshark.org/docs/man-pages/tshark.html) · [DNS fields](https://www.wireshark.org/docs/dfref/d/dns.html) |
| [GoFlow2](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--packet-and-flow-analysis--goflow2) | Ingest NetFlow, IPFIX and sFlow from different exporters and send normalized records to the team's own enrichment and storage pipeline. | [Collector architecture](https://github.com/netsampler/goflow2) |
| [nfdump](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--packet-and-flow-analysis--nfdump) | Collect flows with `nfcapd`, then rank traffic by source or destination over an incident window. Account for the sampling configured on the exporter. | [Filters and aggregation](https://github.com/phaag/nfdump/blob/master/man/nfdump.1) |
| [Globalping](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--active-measurements--globalping) | Compare DNS or HTTP results for an owned service from probes in different networks. Select by geography or ASN and record the responding probe IDs. | [CLI examples and probe selection](https://github.com/jsdelivr/globalping-cli) |
| [iPerf3](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--active-measurements--iperf3) | Measure throughput between cooperating endpoints before and after a change. Save JSON results and keep direction, duration and transport settings comparable. | [Invocation and options](https://software.es.net/iperf/invoking.html) |
| [Flent](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--active-measurements--flent) | Measure round-trip delay while traffic loads a test link in both directions. Use the RRUL test to compare queue management under comparable conditions. | [RRUL and other test definitions](https://flent.org/tests.html) |
| [scamper](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--active-measurements--scamper) | Repeat measurements to known destinations from the same vantage point and process the saved `warts` results when investigating path changes. | [CAIDA measurement tools](https://www.caida.org/catalog/software/scamper/) |
| [LinuxPTP](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--monitoring-alerting--linuxptp) | Query a participating PTP clock with `pmc` to inspect grandmaster identity and offset across a timing-network change. | [Management client](https://www.linuxptp.org/documentation/pmc/) |
| [Network UPS Tools](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--monitoring-alerting--network-ups-tools) | Correlate a rack outage with UPS battery state and charge. The driver determines which values appear in `upsc`. Search for **NUT** in Explore. | [upsc manual](https://networkupstools.org/historic/v2.8.5/docs/man/upsc.html) |

## Provision hosts and build reproducible labs

| Explore card | When to use it | Upstream evidence |
|---|---|---|
| [Netplan](https://steinzi.com/network-automation-landscape/?item=automation-tooling--provisioning-and-host-networking--netplan) | Try an address, bond, VLAN or route change on a Linux host with a timed confirmation. Verify the active configuration after a timeout or cancellation. | [netplan try and rollback caveats](https://netplan.readthedocs.io/en/stable/netplan-try/) |
| [cloud-init](https://steinzi.com/network-automation-landscape/?item=automation-tooling--provisioning-and-host-networking--cloud-init) | Set up a new collector's management NIC at first boot. Match by MAC and use the supported network-v2 fields for the chosen renderer. | [Network configuration v2](https://docs.cloud-init.io/en/latest/reference/network-config-format-v2.html) |
| [MetalLB](https://steinzi.com/network-automation-landscape/?item=automation-tooling--provisioning-and-host-networking--metallb) | Assign a bare-metal Kubernetes LoadBalancer Service an address from a pool and announce it using L2 or BGP. | [Pools and advertisements](https://metallb.io/configuration/) |
| [Canonical MAAS](https://steinzi.com/network-automation-landscape/?item=automation-tooling--provisioning-and-host-networking--canonical-maas) | Select fabrics, VLANs and subnets when commissioning bare-metal hosts so deployed machines receive the intended connectivity. | [MAAS networking model](https://canonical.com/maas/docs/latest/explanation/networking/) |
| [ONIE](https://steinzi.com/network-automation-landscape/?item=automation-tooling--provisioning-and-host-networking--onie) | Bootstrap a compatible bare-metal switch by making its matching NOS installer available through an installer-discovery method supported by the switch. | [Installer discovery order](https://opencomputeproject.github.io/onie/design-spec/discovery.html) |
| [Netopeer2](https://steinzi.com/network-automation-landscape/?item=labbing--lab-tools--netopeer2) | Load deployment YANG models into an isolated sysrepo datastore and exercise a NETCONF client's reads and edits against the lab server. | [NETCONF toolset](https://github.com/CESNET/netopeer2#readme) |
| [SNMP Simulator](https://steinzi.com/network-automation-landscape/?item=labbing--lab-tools--snmp-simulator) | Replay a recorded SNMP agent to test a collector change. Use variation modules when the test requires counters that advance over time. | [Creating fixtures](https://docs.lextudio.com/snmpsim/documentation/building-simulation-data) · [Variation modules](https://docs.lextudio.com/snmpsim/documentation/recording-with-variation-modules) |
| [DMTF Redfish Mockup Server](https://steinzi.com/network-automation-landscape/?item=labbing--lab-tools--dmtf-redfish-mockup-server) | Exercise an out-of-band collector against a saved SmartNIC resource tree. Static mockups suit traversal and parsing tests. | [Server](https://github.com/DMTF/Redfish-Mockup-Server) · [DMTF SmartNIC fixture](https://redfish.dmtf.org/redfish/mockups/v1/1905) |
| [Kathará](https://steinzi.com/network-automation-landscape/?item=labbing--network-virtualization-platforms--kathar%C3%A1) | Share a containerized routing lab, including interface-to-collision-domain assignments, so another engineer can recreate the topology. | [Lab file format](https://www.kathara.org/man-pages/kathara-lab.conf.5.html) |

## Three integrations on existing cards

| Explore card | Integration and operator use | Upstream evidence |
|---|---|---|
| [Netbox Community](https://steinzi.com/network-automation-landscape/?item=network-state--network-source-of-truth--netbox-community) | **OSISM NetBox Manager** turns reviewed YAML into NetBox objects. Its sample inventory shows the relationships between sites, devices, interfaces, VLANs and cables. | [Project and inventory examples](https://github.com/osism/netbox-manager) |
| [Prometheus](https://steinzi.com/network-automation-landscape/?item=telemetry-and-observability--monitoring-alerting--prometheus) | **Blackbox Exporter** probes DNS or HTTP from a known monitoring location. A probe across a change window adds the service view to device telemetry. | [Multi-target exporter walkthrough](https://prometheus.io/docs/guides/multi-target-exporter/) |
| [Nornir](https://steinzi.com/network-automation-landscape/?item=python-eco-system--network-programmability-frameworks--nornir) | **nornir-validate** compares device observations with intended values. Start from the IOS examples for neighbors, interface modes and allowed VLANs. | [Workflow](https://github.com/sjhloco/nornir-validate) · [IOS examples](https://github.com/sjhloco/nornir-validate/blob/v1.0.0/example_validation_files/ios_validations.yml) |

## OpenWrt edge automation with UCI and ubus

On a managed OpenWrt router, UCI gives automation a view of persistent configuration, while ubus exposes the state reported by running services. For a logical interface named `lan`, these read-only commands compare its configuration, any pending edits and netifd's live view. Substitute the logical interface name used on your device. [UCI command implementation](https://github.com/openwrt/uci/blob/master/cli.c) · [ubus](https://github.com/openwrt/ubus) · [netifd interface status](https://github.com/openwrt/netifd/blob/master/ubus.c)

```sh
uci show network.lan
uci changes network
ubus call network.interface.lan status
```

For a planned change, review the UCI edits, commit the network package, reload the relevant service, and check the interface status again. Compare the addresses, routes and interface state with the intended outcome. A successful commit records the configuration. The response from netifd shows what the service applied.

## Evidence behind the examples

The December research used the two pinned public files above, synthetic configurations for jd, check-jsonschema, CUE, Conftest, NetGraph and NetworkX, a synthetic DNS answer, and a read-only Hurl check of Explore. The operator examples elsewhere in the tables are drawn from the linked manuals, project examples and deployment write-ups.

[Artwork sources and credits](practical-tools-review-2026-12-artwork.md)
