# The options in the ``vm()`` define use the exact same field syntax as
# the virt-install command.
#
# See ``virt-install(1)`` for variable details.
#
# If ``virbr0`` doesn't do what you need it to, you may need to set up your own
# bridge using the networking module.
#
# If you do set up your own bridge, make sure your call of this define
# 'require's that network stanza.
#
# @example
#  libvirt::vm { 'test_system':
#     mac_addr          => 'AA:BB:CC:DD:EE:FF',
#     size              => 20,
#     networks          => { 'type' => 'bridge', 'target' =>  'br0' },
#     pxe               => true,
#     disk_opts         => { 'bus' => 'virtio' }
#  }
#
# @attr name
#   Used to name the /usr/sbin/vm-create script
#   No '/' in the name!
#
# @param size
# @param mac_addr
# @param sparse
# @param mem
# @param arch
# @param machine
# @param ostype
# @param osvariant
#   Optimize the guest configuration for a specific operating system (ex.
#   'fedora18', 'rhel7.9', 'winxp').  See `man virt-install` for more information.
#
#   * The default detects the OS from the install media and falls back to
#     `rhel7.0` when nothing can be detected (for example with `pxe`), which
#     keeps virtio disk and network devices. It needs `virt-install` 3.0 or
#     later. A bare `rhel7` is rejected by `virt-install` 4.0 and later (EL9
#     and EL10).
#
# @param bridge
#   A legacy option for connecting to a single bridge. '$bridges' is now the
#   favored option.
#
# @param networks
#   An array of hashes of networks where you can specify both the mac and
#   model of each network if desired.
#
#   This option overrides '$bridge'
#
#   Example:
#     [
#       {
#         'type'        => 'bridge',
#         'target'      => '<bridge>',
#         'mac'         => '<macaddr>', # Optional
#         'model'       => '<model>',   # Optional
#       },
#       {
#         'type'        => 'network'
#         'target'      => '<network1>',
#         'mac'         => '<macaddr>', # Optional
#         'model'       => '<model>',   # Optional
#       }
#     ]
#
# @param vcpus
# @param vcpu_options
#   A hash of options that match the vcpus extended arguments.
#   Options will be passed directly and without translation.
#   Example:
#     { 'maxvcpus'      => '3', 'sockets' => '2' }
#
# @param numatune
#   A hash of options that correspond to the numatune options.
#   Example:
#     { 'nodeset'       => '1,2,3', 'mode' => 'preferred' }
#
# @param cpu
#   A hash of the 'cpu' options:
#     {
#       'name'          => '<cpu_name>',
#       'features'      => ['+<feature>','-<feature>','disable=<feature>']
#       'match'         => <match>
#       'vendor'        => <vendor>
#     }
#
# @param description
# @param security
#   A hash of the 'security' options:
#     {
#       'type'          => '<type>'
#       'label'         => '<label>'
#     }
#
# @param cpuset
# @param full_virt
# @param accelerate
# @param sound
# @param noapic
# @param noacpi
# @param pxe
# @param cdrom_path
# @param location_url
#   This has been overloaded to accept DVD ISO image paths as well.
#   If the target ends in '.iso' the correct option will be used.
#
# @param ks_url
#   Passed to the installer as `inst.ks=`. With an ISO `location_url`, the
#   ISO is booted with `--location` so the kickstart can be passed.
#
# @param target_dir
#   The directory in which to install the VM.
#
# @param disk_bus
#   A legacy option now superseded by '$disk_opts'
#
# @param disk_opts
#   A hash of options as presented to the disk parameter of virt-install
#   Supported options are:
#   bus, perms, cache, format, io, error_policy, serial
#
# @param graphics
#   A hash of options that are passed to the '--graphics' option of
#   virt-install, see the man page for details.
#
#   Example:
#   {
#     'type'            => 'vnc',
#     'port'            => <port>                     #optional
#     'tlsport'         => <spice tls port>           #optional
#     'listen'          => <listen address>           #optional
#     'keymap'          => <virtual keymap>           #optional
#     'password'        => <password>                 #optional
#     'passwordvalidto' => <expire date for password> #optional
#   }
#
# @param virt_type
# @param host_device
# @param watchdog
#   A hash of options to pass to the watchdog option of virt-install.
#   Options are 'model', and 'action'(optional)
#
# @author https://github.com/simp/pupmod-simp-libvirt/graphs/contributors
#
define libvirt::vm (
  Integer              $size,
  Optional[String]     $mac_addr     = undef,
  Boolean              $sparse       = false,
  Integer              $mem          = 512,
  Optional[String]     $arch         = undef,
  Optional[String]     $machine      = undef,
  String               $ostype       = 'linux',
  String               $osvariant    = 'detect=on,name=rhel7.0',
  String               $bridge       = 'virbr0',
  Optional[Array]      $networks     = undef,
  Integer              $vcpus        = 1,
  Optional[Hash]       $vcpu_options = undef,
  Optional[Hash]       $numatune     = undef,
  Optional[Hash]       $cpu          = undef,
  Optional[String]     $description  = undef,
  Optional[Hash]       $security     = undef,
  Optional[String]     $cpuset       = undef,
  Boolean              $full_virt    = true,
  Boolean              $accelerate   = true,
  Boolean              $sound        = true,
  Boolean              $noapic       = false,
  Boolean              $noacpi       = false,
  Boolean              $pxe          = false,
  Optional[String]     $cdrom_path   = undef,
  Optional[String]     $location_url = undef,
  Optional[String]     $ks_url       = undef,
  Stdlib::AbsolutePath $target_dir   = '/var/VM',
  Optional[String]     $disk_bus     = undef,
  Optional[Hash]       $disk_opts    = undef,
  Hash                 $graphics     = { 'type' => 'vnc', 'keymap' => 'en_us' },
  Optional[String]     $virt_type    = undef,
  Optional[String]     $host_device  = undef,
  Hash                 $watchdog     = { 'model' => 'default' }
) {
  include 'libvirt::kvm'

  if !defined(File[$target_dir]) {
    exec { "make ${target_dir}":
      command => "/bin/mkdir -p -m 2755 ${target_dir}",
      onlyif  => "/usr/bin/test ! -d ${target_dir}",
      notify  => File[$target_dir]
    }

    file { $target_dir:
      ensure => 'directory',
      owner  => 'root',
      group  => 'kvm',
      mode   => '2660'
    }
  }

  file { "/usr/local/sbin/vm-create-${name}.sh":
    owner   => 'root',
    group   => 'kvm',
    mode    => '0750',
    content => template('libvirt/newvm.erb'),
    require => File[$target_dir]
  }

  # The script runs in the background, so its output goes to a root-only log
  # that holds the latest attempt. The exec only runs while the domain does
  # not exist and the VM directory is empty; after a failed attempt that left
  # files behind, the log keeps that attempt's error.
  exec { "vm-create-${name}":
    command => "/bin/sh -c 'umask 077; exec /usr/local/sbin/vm-create-${name}.sh > /var/log/vm-create-${name}.log 2>&1' &",
    onlyif  => "/usr/bin/virsh domstate ${name}; /usr/bin/test \$? -ne 0 && /usr/bin/test -z \"\$(/usr/bin/ls '${target_dir}/${name}' 2>/dev/null)\"",
    require => Class['Libvirt::Service'],
  }
}
