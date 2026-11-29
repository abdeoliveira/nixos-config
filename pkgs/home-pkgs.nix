{ pkgs, my-scripts, ... }:

with pkgs; [
  # Custom packages
  gtk3-nocsd
  vesta
  #qtgrace
  grace
  packmol
  my-scripts
  # lammps-interface
  # Other packages
  gh
  # spell checker for the Claude Code prompt (spellcheck in ~/.claude/settings.json), with its dictionary wired in
  (hunspell.withDicts (d: [ d.en_US ]))
]
