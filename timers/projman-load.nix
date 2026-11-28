{ pkgs, my-scripts, ... }:

# projman's load band: probe nanosim, ltsp72, dinamo and SDumont every 5 minutes and write
# ~/.cache/projman/load.json (scripts/projman-load). Own timer rather than simplecron, whose
# single lock would hold the probe back while the hourly restic backup runs.
{
  systemd.user.services.projman-load = {
    Unit = {
      Description = "Probe compute-machine load for projman";
    };

    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.python3}/bin/python3 ${my-scripts}/bin/projman-load --quiet";
      TimeoutStartSec = "120";
    };
  };

  systemd.user.timers.projman-load = {
    Unit = {
      Description = "Run the projman load probe every 5 minutes";
    };

    Timer = {
      OnCalendar = "*:0/5";
      Persistent = false;
    };

    Install = {
      WantedBy = [ "timers.target" ];
    };
  };
}
