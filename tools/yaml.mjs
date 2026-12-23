// Reads a YAML file into plain values, narrowed step by step (a missing key reads as undefined).
import { readFileSync } from "node:fs";
import { parse, parseAllDocuments } from "yaml";

/** @typedef {{ [key: string]: unknown }} Map */
/** @param {unknown} v @returns {v is Map} */
const isMap = (v) => typeof v === "object" && v !== null && !Array.isArray(v);
/** @param {unknown} v @returns {Map} */
export const map = (v) => (isMap(v) ? v : {});
/** @param {unknown} v @returns {v is unknown[]} */
const isList = (v) => Array.isArray(v);
/** @param {unknown} v @returns {unknown[]} */
export const list = (v) => (isList(v) ? v : v === undefined ? [] : [v]);
/** The value at a path of keys. @param {unknown} v @param {string[]} keys @returns {unknown} */
export const at = (v, ...keys) => keys.reduce((/** @type {unknown} */ x, k) => map(x)[k], v);
/** @param {unknown} v */
export const text = (v) => (typeof v === "string" ? v : JSON.stringify(v ?? null));
/** @param {string} file @returns {Map} */
export const load = (file) => map(parse(readFileSync(file, "utf8")));
/** Every document of a file that holds several. @param {string} file @returns {Map[]} */
export const loadAll = (file) =>
  parseAllDocuments(readFileSync(file, "utf8")).map((d) => {
    if (d.errors[0]) throw d.errors[0];
    return map(d.toJS());
  });
