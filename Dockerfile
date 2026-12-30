FROM alpine:3.22

RUN apk add build-base autoconf automake libtool cmake linux-headers zlib-dev \
    R R-dev R-doc ttf-liberation

WORKDIR /app

RUN Rscript --vanilla -e \
    "options(warn=2); install.packages(c('remotes','shinylight','MASS','rpart'), \
    repos='https://cloud.r-project.org')"
RUN Rscript --vanilla -e \
    "options(warn=2); remotes::install_github('pvermees/GeoplotR', upgrade='never')"

COPY DESCRIPTION /app/DESCRIPTION
COPY NAMESPACE /app/NAMESPACE
COPY R /app/R
COPY inst /app/inst
COPY build/start-gui.R /app/build/start-gui.R

CMD ["Rscript", "--vanilla", "build/start-gui.R", "0.0.0.0:80"]
