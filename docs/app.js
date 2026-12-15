(() => {
  const DEFAULT_PLACEHOLDER = "<BIKE_IP>";
  const ipInput = document.getElementById("bike-ip");
  const codeTemplates = [];

  // Wrap every <pre> in a container with a Copy button and save original template text
  document.querySelectorAll("pre").forEach((pre) => {
    const code = pre.querySelector("code") || pre;
    codeTemplates.push({ el: code, template: code.textContent });

    const wrap = document.createElement("div");
    wrap.className = "code-wrap";
    pre.parentNode.insertBefore(wrap, pre);
    wrap.appendChild(pre);

    const btn = document.createElement("button");
    btn.type = "button";
    btn.className = "copy-btn";
    btn.textContent = "Copy";
    btn.addEventListener("click", () => copyText(code.textContent, btn));
    wrap.appendChild(btn);
  });

  const promptEl = document.getElementById("agent-prompt-text");
  const promptTemplate = promptEl ? promptEl.textContent : "";

  function sanitizeIp(raw) {
    const cleaned = (raw || "").trim().replace(/[^0-9a-zA-Z.:-]/g, "");
    return cleaned || DEFAULT_PLACEHOLDER;
  }

  function applyIp() {
    const val = sanitizeIp(ipInput ? ipInput.value : "");
    codeTemplates.forEach(({ el, template }) => {
      el.textContent = template.replaceAll(DEFAULT_PLACEHOLDER, val);
    });
    if (promptEl) {
      promptEl.textContent = promptTemplate.replaceAll(DEFAULT_PLACEHOLDER, val);
    }
  }

  async function copyText(text, btn) {
    try {
      await navigator.clipboard.writeText(text);
    } catch {
      const ta = document.createElement("textarea");
      ta.value = text;
      ta.style.position = "fixed";
      ta.style.opacity = "0";
      document.body.appendChild(ta);
      ta.select();
      document.execCommand("copy");
      document.body.removeChild(ta);
    }
    const orig = btn.textContent;
    btn.textContent = "Copied!";
    btn.classList.add("copied");
    setTimeout(() => {
      btn.textContent = orig;
      btn.classList.remove("copied");
    }, 1600);
  }

  if (ipInput) {
    ipInput.addEventListener("input", applyIp);
  }

  const copyPromptBtns = [
    document.getElementById("copy-agent-prompt-hero"),
    document.getElementById("copy-agent-prompt-section")
  ].filter(Boolean);

  copyPromptBtns.forEach((btn) => {
    btn.addEventListener("click", () => {
      if (promptEl) copyText(promptEl.textContent, btn);
    });
  });
})();
