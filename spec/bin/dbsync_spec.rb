require "rails_helper"
require "open3"

RSpec.describe "bin/dbsync" do
  # Runs in an app folder of its own, where bin/rails, bin/dbdownload and config/deploy.yml are fakes, and ssh
  # and the PostgreSQL client tools come first in PATH. Each fake records its call in calls.log;
  # pg_restore exits with PG_RESTORE_STATUS, and with DUMP_STATUS when it only lists the dump.
  def fake_app(directory)
    write_command(directory, "bin/rails", <<~BASH)
      echo "rails $1 $2" >> "#{directory}/calls.log"
      if [ "$1" = "runner" ]; then echo '{"database":"podi_development","host":"localhost"}'; fi
    BASH
    write_command(directory, "bin/dbdownload", %(echo "dbdownload" >> "#{directory}/calls.log"))
    write_deploy_config(directory)
    write_command(directory, "fakes/pg_restore", <<~BASH)
      echo "pg_restore $*" >> "#{directory}/calls.log"
      if [ "$1" = "--list" ]; then exit "${DUMP_STATUS}"; fi
      exit "${PG_RESTORE_STATUS}"
    BASH
    %w[ssh dropdb createdb].each do |command|
      write_command(directory, "fakes/#{command}", %(echo "#{command} $*" >> "#{directory}/calls.log"))
    end
  end

  def write_deploy_config(directory)
    FileUtils.mkdir_p("#{directory}/config")
    File.write("#{directory}/config/deploy.yml", <<~YAML)
      service: fakeapp
      ssh:
        user: deployer
      accessories:
        postgres:
          host: db.example.test
          env:
            clear:
              POSTGRES_DB: fakeapp_production
    YAML
  end

  def write_command(directory, name, body)
    path = File.join(directory, name)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, "#!/usr/bin/env bash\n#{body}")
    File.chmod(0o755, path)
  end

  def sync(directory, *arguments, pg_restore_status: 0, dump_status: 0)
    environment = {
      "PATH" => "#{directory}/fakes:#{ENV.fetch('PATH')}",
      "PG_RESTORE_STATUS" => pg_restore_status.to_s,
      "DUMP_STATUS" => dump_status.to_s
    }
    Open3.capture2e(environment, Rails.root.join("bin/dbsync").to_s, *arguments, chdir: directory)
  end

  def calls(directory)
    File.read("#{directory}/calls.log")
  end

  it "restores the newest dump from the backup, then migrates", :aggregate_failures do
    Dir.mktmpdir do |directory|
      fake_app(directory)

      _output, status = sync(directory)

      expect(status).to be_success
      expect(calls(directory)).to include("dbdownload", "dropdb --force --if-exists", "createdb")
      expect(calls(directory)).to include("pg_restore", "-d podi_development latest.dump")
      expect(calls(directory)).to include("rails db:environment:set", "rails db:migrate", "rails db:test:prepare")
      expect(calls(directory)).not_to include("ssh")
    end
  end

  it "stops before dropping the database when pg_restore cannot read the dump", :aggregate_failures do
    Dir.mktmpdir do |directory|
      fake_app(directory)

      output, status = sync(directory, dump_status: 1)

      expect(status).not_to be_success
      expect(output).to include("ERROR during: 'pg_restore --list")
      expect(calls(directory)).not_to include("dropdb")
    end
  end

  it "stops before migrating when pg_restore fails", :aggregate_failures do
    Dir.mktmpdir do |directory|
      fake_app(directory)

      output, status = sync(directory, pg_restore_status: 1)

      expect(status).not_to be_success
      expect(output).to include("ERROR during: 'pg_restore")
      expect(calls(directory)).not_to include("rails db:migrate")
    end
  end

  it "dumps the live database over SSH with --server", :aggregate_failures do
    Dir.mktmpdir do |directory|
      fake_app(directory)

      _output, status = sync(directory, "--server")

      expect(status).to be_success
      expect(calls(directory)).to include("ssh deployer@db.example.test", "fakeapp-postgres pg_dump")
      expect(calls(directory)).to include("fakeapp_production")
      expect(calls(directory)).to include("-d podi_development latest.dump")
      expect(calls(directory)).not_to include("dbdownload")
    end
  end
end
