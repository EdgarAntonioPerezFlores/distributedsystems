#!/usr/bin/env bash
# Ejecuta una validación local en Jenkins sin conectar credenciales ni servicios del catálogo.
set -euo pipefail
umask 077
root="$(git rev-parse --show-toplevel)"
revision="$(git -C "$root" rev-parse HEAD)"
work="$(mktemp -d)"
name="k3s-jenkins-lab-${work##*.}"
created=false
cleanup() {
  if [[ $created == true ]]; then docker stop --time 15 "$name" >/dev/null; fi
  find "$work" -depth -delete
}
trap cleanup EXIT
mkdir -p "$work/src" "$work/home/init.groovy.d"
git -C "$root" archive "$revision" | tar -x -C "$work/src"
cat >"$work/home/init.groovy.d/90-lab.groovy" <<'GROOVY'
import hudson.model.FreeStyleProject
import hudson.security.FullControlOnceLoggedInAuthorizationStrategy
import hudson.security.HudsonPrivateSecurityRealm
import hudson.tasks.Shell
import jenkins.model.Jenkins

def jenkins = Jenkins.get()
def users = new HudsonPrivateSecurityRealm(false)
users.createAccount('lab', UUID.randomUUID().toString())
jenkins.setSecurityRealm(users)
def auth = new FullControlOnceLoggedInAuthorizationStrategy()
auth.setAllowAnonymousRead(true)
jenkins.setAuthorizationStrategy(auth)
jenkins.setNumExecutors(1)
def job = jenkins.createProject(FreeStyleProject, 'k3s-local-validation')
job.buildersList.add(new Shell('''#!/bin/bash
set -euo pipefail
cd /fixture
bash -n scripts/k3s-arranque-verificacion.sh
bash -n scripts/k3s-actualizar-ip-lan.sh
bash -n tests/ingress-auth-rate-lab.sh
test "$(grep -Ec '^- \\[[x ]\\] ' PLATFORM-MIGRATION-PLAN.md)" = 49
echo "PASS sintaxis de tres scripts y 49 casillas del plan"
'''))
jenkins.save()
job.scheduleBuild2(0)
GROOVY
chmod -R a+rX "$work/src" "$work/home"
chmod a+rx "$work/src" "$work/home" "$work/home/init.groovy.d"
image="${JENKINS_IMAGE:-jenkins/jenkins:lts-jdk21}"
docker create --rm --name "$name" --memory 1024m --cpus 1 --pids-limit 256 \
  --publish 127.0.0.1::8080 --env 'JAVA_OPTS=-Djenkins.install.runSetupWizard=false -Xmx512m' \
  "$image" >"$work/container"
docker cp "$work/src" "$name:/fixture"
docker cp "$work/home/." "$name:/var/jenkins_home/"
docker start "$name" >/dev/null
created=true
url="http://$(docker port "$name" 8080/tcp)"
printf 'Fuente %s\nImagen %s\n' "$revision" "$(docker image inspect "$image" --format '{{index .RepoDigests 0}}')"
result=""
for attempt in $(seq 1 40); do
  result="$(curl --silent --fail --max-time 3 "$url/job/k3s-local-validation/lastBuild/api/json?tree=result" 2>/dev/null || true)"
  if [[ $result =~ SUCCESS|FAILURE|ABORTED|UNSTABLE ]]; then break; fi
  sleep 2
done
curl --silent --show-error --fail "$url/job/k3s-local-validation/lastBuild/consoleText"
[[ $result == *SUCCESS* ]]
if [[ -n ${1:-} ]]; then
  view="$url/job/k3s-local-validation/lastBuild/console"
  if [[ -n ${JENKINS_CAPTURE_TOOL:-} ]]; then
    "$JENKINS_CAPTURE_TOOL" "$view" "$1"
  else
    timeout 25 firefox --headless --window-size=1440,1000 --screenshot "$1" \
      "$view" >"$work/firefox.log" 2>&1 || true
  fi
  [[ -s $1 ]] || echo 'PNG omitido: Firefox no produjo un archivo'
fi
