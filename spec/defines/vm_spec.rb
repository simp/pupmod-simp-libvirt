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

        it { is_expected.to create_file('/var/log/vm-create-foo_vm.log').with_mode('0600').with_replace(false) }

        it {
          is_expected.to create_exec('vm-create-foo_vm')
            .with_command('/usr/local/sbin/vm-create-foo_vm.sh >> /var/log/vm-create-foo_vm.log 2>&1 &')
            .that_requires('File[/var/log/vm-create-foo_vm.log]')
        }
      end
    end
  end
end
