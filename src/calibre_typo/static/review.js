// Clicking the chosen decision again clears it, leaving the fix for later
for (const group of document.querySelectorAll(".segmented")) {
  let chosen = group.querySelector("input:checked");
  const choose = (input) => {
    for (const other of group.querySelectorAll("input")) other.checked = other === input;
    chosen = input;
  };
  group.addEventListener("click", (event) => {
    const input = event.target;
    if (!(input instanceof HTMLInputElement)) return;
    choose(input === chosen ? null : input);
  });

  // Typing a correction approves it; putting the original back undoes that
  const text = group.closest(".fix-foot")?.querySelector("textarea[data-original]");
  const approve = group.querySelector('input[value="approve"]');
  if (!text || !approve || approve.disabled) continue;
  text.addEventListener("input", () => {
    const changed = text.value !== text.dataset.original;
    if (changed && !chosen) choose(approve);
    else if (!changed && chosen === approve) choose(null);
  });
}
