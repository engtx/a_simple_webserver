Cyrusbavarian.com
a simple webserver built using php, and javascript running in a docker container

# prestart.sh
This script is built into the docker container via Dockerfile and will run before the container starts up. Changes to the prestart.sh script requires a new build (see next)

# build container
$ docker build -t lamp:latest .

# configure API and Database
Don't put sensitive info in your git project.
use the conf/env.list.template, copy to env.list and assign url's / ip's to point to the api. in your web source reference the env var

# run container
$ docker compose up
or
$ docker compose up -d
or
$ test.sh
