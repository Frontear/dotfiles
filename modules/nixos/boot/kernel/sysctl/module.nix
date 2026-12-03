{
  ...
}:
{
  config = {
    boot.kernel.sysctl = {
      # Enable SysRq in the event of system freeze, to help "gracefully" clean up.
      "kernel.sysrq" = 1;

      # More sane values for writing out data from memory to disk.
      # Nix can cause a significant amount of I/O churn, which leads to
      # stalls across the system. By reducing the amount of data that can build
      # up in memory, writes can happen faster and stalls are prevented, at the
      # cost of potentially slowing down overall I/O performance.
      #
      # TODO: dynamically tune these to hardware?
      "vm.dirty_bytes" = 512 * 1024 * 1024; # 512 MiB
      "vm.dirty_background_bytes" = 128 * 1024 * 1024; # 128 MiB
    };
  };
}