# @summary Install the puppetserver
#
# @param package_name
#   The name of the server package to be installed
# @param package_ensure
#   Should be set to installed, latest, or a specific version
# @param version
#   The major version of openvox that the release package is for. It is only
#   used in the defaults of `release_package_url` and `release_package_name`.
# @param release_package_url
#   The url for the release package to be installed for openvox. When this is
#   set to a package with a different name, set `release_package_name` to
#   that name as well.
# @param release_package_name
#   The name of the package that `release_package_url` installs. Puppet uses
#   it to check whether the release package is already installed, so it must
#   match the package at `release_package_url`. With a name that does not
#   match, the package is fetched again on every run.
# @param install_release_package
#   Whether to install the openvox release package from
#   `release_package_url`, which adds the openvox yum repository, before the
#   server package. Not used when `pupmod::openvox_rpm_path` is set.
class pupmod::master::install (
  String[1]       $package_name            = pupmod::server_distribution() ? { 'PE' => 'pe-puppetserver', default => 'openvox-server' },
  String[1]       $package_ensure          = pick(getvar('pupmod::master::package_ensure'), 'installed'),
  Integer         $version                 = 9,
  Stdlib::HTTPUrl $release_package_url     = "${pupmod::openvox_base_url}/openvox${version}-release-el-${facts['os']['release']['major']}.noarch.rpm",
  String[1]       $release_package_name    = "openvox${version}-release",
  Boolean         $install_release_package = false,
) {
  assert_private()

  if pupmod::server_distribution() != 'PE' {
    if $package_name == 'openvox-server' {
      # If pupmod::openvox_rpm_path is given, install it directly
      if $pupmod::openvox_rpm_path {
        package { $package_name:
          ensure => $package_ensure,
          source => $pupmod::openvox_rpm_path,
        }
      } elsif $install_release_package {
        # If the pupmod::openvox_rpm_path is not provided install the release and server packages
        # The package is named, with the URL as its source, so that it is
        # looked up in the RPM database. `rpm -q <URL>` downloads the file and
        # reports it as installed. `source` is only used with `installed`,
        # and a server version or `latest` does not apply to this package.
        if $package_ensure in ['absent', 'purged'] {
          # The server package is removed first, while its repository is
          # still there.
          package { $package_name:
            ensure => $package_ensure,
            before => Package[$release_package_name],
          }
          package { $release_package_name:
            ensure => $package_ensure,
          }
        } else {
          package { $release_package_name:
            ensure => 'installed',
            source => $release_package_url,
          }
          package { $package_name:
            ensure  => $package_ensure,
            require => Package[$release_package_name],
          }
        }
      } else {
        package { $package_name:
          ensure => $package_ensure,
        }
      }
    } else {
      package { $package_name:
        ensure => $package_ensure,
      }
    }
  }
}
