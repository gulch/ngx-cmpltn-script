#!/bin/bash

# Nginx Compilation Script for Debian-based amd64 OS
# Source: https://github.com/xddxdd/dockerfiles/blob/master/dockerfiles/nginx/template.Dockerfile
# Run: bash ngx.sh
# Dependencies: 
#  apt install git checkinstall autoconf automake cmake ninja-build libtool wget unzip patch libmimalloc-dev libpcre3-dev zlib1g-dev libatomic-ops-dev libpcre2-dev libzstd-dev libpthread-stubs0-dev libbrotli-dev golang
#
# 

print_message () {
	echo -e "\e[33m>"
  	echo ">>>"
	echo ">>>>>  $1  >>>>> "
	echo ">>>"
	echo -e ">\e[0m"
}

function calculate_time_taken() {
	end_time=$1
	start_time=$2

	time_taken=$(( ${end_time} - ${start_time} ))
	if [ ${time_taken} -gt 60 ]; then
		min=$(expr $time_taken / 60)
		sec=$(expr $time_taken % 60)
		print_message "NGINX compilation completed in ${min} min ${sec} sec"
	else
		print_message "NGINX compilation completed in ${time_taken} sec"
	fi
}

NGINX_VERSION="1.31.10"

PCRE_VERSION="10.49" # https://github.com/PCRE2Project/pcre2/releases

OPENSSL_VERSION="4.1.1" # https://openssl-library.org/source/

ZLIB_NG_VERSION="2.3.3" # https://github.com/zlib-ng/zlib-ng.git

GCC_FLAGS="-O3 -march=native -mtune=native -mprefer-vector-width=512"

CURRENT_DATE=$(date +'%Y%m%d_%H%M')

SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

DIR_NAME=nginx-${CURRENT_DATE}

PROJECT_DIR=${SCRIPT_DIR}/${DIR_NAME}


cd ${SCRIPT_DIR} \
&& print_message "Download Nginx" \
&& git clone --depth 1 --recursive -j8 -b release-${NGINX_VERSION} https://github.com/nginx/nginx.git ${DIR_NAME} \
&& rm -rf ${PROJECT_DIR}/docs/html/* \
&& cd ${PROJECT_DIR} \
&& print_message "Nginx Patch: nginx-start-time.patch" \
&& wget -q https://raw.githubusercontent.com/gulch/ngx-cmpltn-script/master/nginx-start-time.patch \
&& patch -p1 < nginx-start-time.patch \
&& print_message "PCRE2" \
&& wget -q https://github.com/PCRE2Project/pcre2/releases/download/pcre2-${PCRE_VERSION}/pcre2-${PCRE_VERSION}.tar.gz \
&& tar -zxf pcre2-${PCRE_VERSION}.tar.gz && mv pcre2-${PCRE_VERSION} pcre \
&& cd pcre \
&& CFLAGS="-fPIC ${GCC_FLAGS}" ./configure --disable-shared --enable-static --enable-pcre2-8 --enable-unicode --enable-jit \
&& cd ${PROJECT_DIR} \
&& print_message "Zlib NG" \
&& git clone -b ${ZLIB_NG_VERSION} https://github.com/zlib-ng/zlib-ng.git zlib && cd zlib \
&& sed -i "s/compat=0/compat=1/" configure && sed -i "s/-O2/${GCC_FLAGS}/" configure \
&& ./configure --zlib-compat --static && make && cd .. \
&& print_message "Nginx Module: Headers More" \
&& git clone https://github.com/openresty/headers-more-nginx-module.git \
&& print_message "Nginx Module: ZStandart" \
&& git clone -q --depth 1 --recursive -j8 https://github.com/tokers/zstd-nginx-module  \
&& print_message "Nginx Module: Brotli" \
&& git clone -q --depth 1 --recurse-submodules -j8 --single-branch https://github.com/google/ngx_brotli \
&& cd ngx_brotli/deps/brotli && mkdir out && cd out \
&& cmake -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF \
         -DCMAKE_C_FLAGS="${GCC_FLAGS} -funroll-loops -ffunction-sections -fdata-sections" \
         -DCMAKE_INSTALL_PREFIX=./installed .. \
&& cmake --build . --config Release --target brotlienc brotlidec \
&& cd ${PROJECT_DIR} \
&& print_message "OpenSSL" \
&& wget -q https://github.com/openssl/openssl/releases/download/openssl-${OPENSSL_VERSION}/openssl-${OPENSSL_VERSION}.tar.gz \
&& mkdir openssl && tar -zxf openssl-${OPENSSL_VERSION}.tar.gz -C openssl --strip-components=1 && rm openssl-${OPENSSL_VERSION}.tar.gz \
&& print_message "Nginx Configure" \
&& mkdir -p /var/cache/nginx/client_temp \
&& mkdir -p /etc/nginx \
&& mkdir -p /var/log/nginx \
&& sed -i -e 's@<hr><center>nginx</center>@@g' ${PROJECT_DIR}/src/http/ngx_http_special_response.c \
&& auto/configure --prefix=/etc/nginx --sbin-path=/usr/sbin/nginx --modules-path=/usr/lib/nginx/modules --conf-path=/etc/nginx/nginx.conf --error-log-path=/var/log/nginx/error.log --http-log-path=/var/log/nginx/access.log --pid-path=/var/run/nginx.pid --lock-path=/var/run/nginx.lock --http-client-body-temp-path=/var/cache/nginx/client_temp --http-proxy-temp-path=/var/cache/nginx/proxy_temp --http-fastcgi-temp-path=/var/cache/nginx/fastcgi_temp --http-uwsgi-temp-path=/var/cache/nginx/uwsgi_temp --http-scgi-temp-path=/var/cache/nginx/scgi_temp \
--user=www-data --group=www-data \
--without-http_ssi_module \
--without-http_userid_module \
--without-http_mirror_module \
--without-http_autoindex_module \
--without-http_geo_module \
--without-http_split_clients_module \
--without-http_referer_module \
--without-http_uwsgi_module \
--without-http_scgi_module \
--without-http_grpc_module \
--without-http_memcached_module \
--without-http_limit_conn_module \
--without-http_limit_req_module \
--without-http_browser_module \
--without-http_empty_gif_module \
--without-http_upstream_hash_module \
--without-http_upstream_ip_hash_module \
--without-http_upstream_least_conn_module \
--without-http_upstream_random_module \
--without-http_upstream_keepalive_module \
--without-http_upstream_zone_module \
--with-compat \
--with-threads \
--with-file-aio \
--with-http_auth_request_module \
--with-http_gzip_static_module \
--with-http_ssl_module \
--with-http_v2_module \
--with-http_v3_module \
--with-libatomic \
--with-pcre-jit \
--with-pcre=${PROJECT_DIR}/pcre \
--with-zlib=${PROJECT_DIR}/zlib \
--add-module=${PROJECT_DIR}/ngx_brotli \
--add-module=${PROJECT_DIR}/zstd-nginx-module \
--add-module=${PROJECT_DIR}/headers-more-nginx-module \
--with-openssl=${PROJECT_DIR}/openssl \
--with-openssl-opt="no-module no-legacy no-docs no-tests no-apps \
  no-dtls no-gost no-idea no-camellia no-whirlpool \
  enable-tls1 enable-tls1_1 \
  enable-ec_nistp_64_gcc_128 enable-quic enable-ktls enable-tfo -march=native \
  zlib --with-zlib-include=${PROJECT_DIR}/zlib --with-zlib-lib=${PROJECT_DIR}/zlib \
  enable-brotli --with-brotli-include=${PROJECT_DIR}/ngx_brotli/deps/brotli/c/include --with-brotli-lib=${PROJECT_DIR}/ngx_brotli/deps/brotli/out" \
--with-cc-opt="${GCC_FLAGS} -DTCP_FASTOPEN=23 -fhardened -flto=auto" \
--with-ld-opt="-lmimalloc" \
&& sed -i '/conf\/koi/d' ${PROJECT_DIR}/objs/Makefile \
&& sed -i '/conf\/win/d' ${PROJECT_DIR}/objs/Makefile \
&& sed -i "s|\(/lib/libcrypto\.a\)|\1 -L${PROJECT_DIR}/ngx_brotli/deps/brotli/out -lbrotlidec -lbrotlienc -lbrotlicommon|" ${PROJECT_DIR}/objs/Makefile \
&& read -p "Press ENTER to start compilation..." \
&& NGINX_COMPILATION_START_TIME=$(date +%s) \
&& make -j $(nproc) \
&& calculate_time_taken $(date +%s) $NGINX_COMPILATION_START_TIME \
&& print_message "Make DEB package" \
&& checkinstall -y --type=debian --pkgname=nginx --pkgversion=${NGINX_VERSION}-${CURRENT_DATE} --nodoc --install=no \
&& print_message "DONE 🎉"
