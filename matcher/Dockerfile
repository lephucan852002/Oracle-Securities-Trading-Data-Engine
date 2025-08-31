FROM oraclelinux:8-slim

RUN microdnf install -y \
    gcc-c++ \
    make \
    wget \
    unzip \
    && microdnf clean all

WORKDIR /app

# Download and install Oracle Instant Client
RUN wget https://download.oracle.com/otn_software/linux/instantclient/instantclient-basiclite-linuxx64.zip && \
    unzip instantclient-basiclite-linuxx64.zip -d /usr/local && \
    rm instantclient-basiclite-linuxx64.zip

RUN wget https://download.oracle.com/otn_software/linux/instantclient/instantclient-sdk-linuxx64.zip && \
    unzip instantclient-sdk-linuxx64.zip -d /usr/local && \
    rm instantclient-sdk-linuxx64.zip

ENV ORACLE_HOME=/usr/local/instantclient_21_11
ENV LD_LIBRARY_PATH=$ORACLE_HOME
ENV PATH=$ORACLE_HOME:$PATH

# Copy source code
COPY . .

# Build the matcher
RUN g++ -I$ORACLE_HOME/sdk/include -L$ORACLE_HOME -locci -lclntsh main.cpp -o matcher

# Copy and make script executable
COPY run_automated.sh .
RUN chmod +x run_automated.sh

# Run automated script
CMD ["/app/run_automated.sh"]