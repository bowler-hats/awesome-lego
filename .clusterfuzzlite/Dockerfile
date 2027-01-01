# Image of the build of the fuzz targets (ClusterFuzzLite, workflow Fuzzing): OSS-Fuzz's Python builder, which brings
# Python, Atheris and PyInstaller; the scripts use the standard library only, so nothing else is installed.
# Pinned by digest; the image is rebuilt upstream every day, and Renovate renews the digest once a month (renovate.json).
FROM gcr.io/oss-fuzz-base/base-builder-python:v1@sha256:305dcef4d002898941a92580ab0014cacecf6a6ea368abc9a9707cbf979e1c9d
COPY . $SRC/awesome-lego
WORKDIR $SRC/awesome-lego
COPY .clusterfuzzlite/build.sh $SRC/
