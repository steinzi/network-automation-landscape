// Landscape2 handles same-origin links as app routes. Let the browser open
// the static reports linked from the site footer.
(() => {
  const { base_path, footer } = window.baseDS;
  if (!footer?.text) return;
  const reports = new URL((base_path || "").replace(/\/$/, "") + "/research/", window.location.origin);
  const template = document.createElement("template");
  template.innerHTML = footer.text;
  for (const link of template.content.querySelectorAll("a[href]")) {
    const url = new URL(link.getAttribute("href"), window.location.href);
    if (url.origin === reports.origin && url.pathname.startsWith(reports.pathname)) {
      link.relList.add("external");
    }
  }
  footer.text = template.innerHTML;
})();

// Landscape2 includes the section in each card URL. Resolve old bookmarks
// against this build so moving a card never requires a duplicate placement.
(() => {
  const url = new URL(window.location.href);
  const previousId = url.searchParams.get("item");
  if (!previousId) return;

  const movedCards = new Map([
    ["automation-tooling--data-processing-tools--ansible-lint", "ansible-lint"],
    ["automation-tooling--data-processing-tools--netconan", "netconan"],
    ["automation-tooling--data-processing-tools--yamllint", "yamllint"],
    ["golang-eco-system--software-libraries--gnmic", "gNMIc"],
    ["network-state--network-discovery-assurance--serviceradar", "ServiceRadar"],
    ["network-state--testing-compliance---querying--narrowin-lightweight-network-explorer", "narrowin Lightweight Network Explorer"],
    ["reporting-insights--business-intelligence--nautobot-golden-config", "Nautobot Golden Config"],
    ["telemetry-and-observability--monitoring-alerting--netos-netops", "Netos NetOps"],
  ]);

  const name = movedCards.get(previousId);
  if (!name) return;
  const card = window.baseDS.items.find(item => item.name === name);
  if (card && card.id !== previousId) {
    url.searchParams.set("item", card.id);
    window.history.replaceState(window.history.state, "", url);
  }
})();
