(function () {
  var slots = document.querySelectorAll("[data-latest-release]");

  if (!slots.length) return;

  fetch("https://api.github.com/repos/Siphelis/EbonAPI/releases/latest")
    .then(function (answer) { return answer.ok ? answer.json() : null; })
    .then(function (release) {
      if (!release || !release.tag_name) return;

      var version = release.tag_name.replace(/^v/, "");

      slots.forEach(function (slot) { slot.textContent = " " + version; });
    })
    .catch(function () {});
})();
