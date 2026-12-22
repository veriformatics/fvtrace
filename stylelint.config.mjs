// Flat specificity keeps the GUI's cascade predictable (`.agent/law/design.md` quality floor).
export default {
  extends: ["stylelint-config-standard"],
  rules: {
    "selector-max-id": 0,
    "selector-max-specificity": "0,2,1",
  },
};
