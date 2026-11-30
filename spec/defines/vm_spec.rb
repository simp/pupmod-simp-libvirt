require 'spec_helper'

describe 'libvirt::vm' do
  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) do
        os_facts
      end

      let(:title) { 'foo_vm' }

      {
        default: {
          size: 50,
          pxe: true,
          target_dir: '/tmp/test_libvirt',
        },
        larger_disk_size: {
          size: 100,
          pxe: true,
          target_dir: '/tmp/test_libvirt',
        },
        specify_disk_opts: {
          size: 100,
          disk_opts: { 'bus' => '1', 'format' => 'qcow', 'io' => 'test' },
          pxe: true,
          target_dir: '/tmp/test_libvirt',
        },
        increased_vcpus: {
          vcpus: 4,
          size: 50,
          pxe: true,
          target_dir: '/tmp/test_libvirt',
        },
        larger_memory_size: {
          mem: 1024,
          size: 50,
          pxe: true,
          target_dir: '/tmp/test_libvirt',
        },
      }.each do |name, testcase|
        context "when test case = #{name}" do
          let(:params) do
            testcase
          end
          let(:create_vm) { File.binread("#{File.dirname(__FILE__)}/data/#{name}.txt") }

          it { is_expected.to create_file('/tmp/test_libvirt').with_ensure('directory') }

          it { is_expected.to create_file('/usr/local/sbin/vm-create-foo_vm.sh').with_content(create_vm) }
        end
      end

      context 'with a location_url and ks_url' do
        let(:params) do
          {
            size: 50,
            location_url: 'http://example.com/os',
            ks_url: 'http://example.com/ks.cfg',
            target_dir: '/tmp/test_libvirt',
          }
        end

        it { is_expected.to create_file('/usr/local/sbin/vm-create-foo_vm.sh').with_content(%r{ -x inst\.ks=http://example\.com/ks\.cfg}) }
        it { is_expected.to create_file('/usr/local/sbin/vm-create-foo_vm.sh').without_content(%r{ -x ks=}) }
      end

      context 'with default parameters' do
        let(:params) { { size: 50, pxe: true, target_dir: '/tmp/test_libvirt' } }

        it { is_expected.not_to contain_file('/var/log/vm-create-foo_vm.log') }

        it {
          is_expected.to create_exec('vm-create-foo_vm')
            .with_command("/bin/sh -c 'umask 077; exec /usr/local/sbin/vm-create-foo_vm.sh > /var/log/vm-create-foo_vm.log 2>&1' &")
            .with_onlyif(%(/usr/bin/virsh domstate foo_vm; /usr/bin/test $? -ne 0 && /usr/bin/test -z "$(/usr/bin/ls '/tmp/test_libvirt/foo_vm' 2>/dev/null)"))
            .that_requires('Class[Libvirt::Service]')
        }
      end

      context 'with an ISO location_url' do
        let(:base) { { size: 50, location_url: '/isos/rhel9.iso', target_dir: '/tmp/test_libvirt' } }

        context 'without ks_url' do
          let(:params) { base }

          it { is_expected.to create_file('/usr/local/sbin/vm-create-foo_vm.sh').with_content(%r{ -c /isos/rhel9\.iso$}) }
        end

        context 'with ks_url' do
          let(:params) { base.merge(ks_url: 'http://example.com/ks.cfg') }

          it { is_expected.to create_file('/usr/local/sbin/vm-create-foo_vm.sh').with_content(%r{ -l /isos/rhel9\.iso -x inst\.ks=http://example\.com/ks\.cfg$}) }
        end
      end

      context 'with vcpu_options' do
        let(:base) { { size: 50, pxe: true, vcpus: 2, target_dir: '/tmp/test_libvirt' } }

        context 'with valid options' do
          let(:params) { base.merge(vcpu_options: { 'maxvcpus' => '4', 'cores' => '2' }) }

          it { is_expected.to create_file('/usr/local/sbin/vm-create-foo_vm.sh').with_content(%r{ --vcpus=2,maxvcpus=4,cores=2 }) }
        end

        context 'with an invalid option' do
          let(:params) { base.merge(vcpu_options: { 'maxvcpus' => '4', 'bogus' => '1' }) }

          it { is_expected.to compile.and_raise_error(%r{vcpu_options was passed an invalid option}) }
        end
      end

      context 'with a graphics password expiry' do
        let(:params) do
          {
            size: 50,
            pxe: true,
            target_dir: '/tmp/test_libvirt',
            graphics: { 'type' => 'vnc', 'password' => 'secret', 'passwordvalidto' => '2030-01-01T00:00:00' },
          }
        end

        it { is_expected.to create_file('/usr/local/sbin/vm-create-foo_vm.sh').with_content(%r{ --graphics vnc,password=secret,passwordValidTo=2030-01-01T00:00:00 }) }
      end

      context 'with disk_bus' do
        let(:base) { { size: 50, pxe: true, disk_bus: 'sata', target_dir: '/tmp/test_libvirt' } }

        context 'without disk_opts' do
          let(:params) { base }

          it { is_expected.to create_file('/usr/local/sbin/vm-create-foo_vm.sh').with_content(%r{,sparse='false',bus=sata }) }
        end

        context 'with a bus in disk_opts' do
          let(:params) { base.merge(disk_opts: { 'bus' => 'scsi', 'cache' => 'none' }) }

          it { is_expected.to create_file('/usr/local/sbin/vm-create-foo_vm.sh').with_content(%r{,sparse='false',bus=scsi,cache=none }) }
        end
      end
    end
  end
end
