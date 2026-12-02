FROM ruby:4.0.10-slim

WORKDIR /rails

RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y \
      build-essential \
      git \
      libyaml-dev \
      libsqlite3-dev \
      sqlite3 \
      pkg-config \
      libvips && \
    rm -rf /var/lib/apt/lists/*

ENV RAILS_ENV=development

COPY Gemfile Gemfile.lock ./

RUN bundle install

COPY . .

RUN groupadd --system rails && \
    useradd --system --gid rails --create-home rails && \
    chown -R rails:rails /rails

USER rails

EXPOSE 3000

ENTRYPOINT ["./bin/docker-entrypoint"]

CMD ["./bin/rails", "server", "-b", "0.0.0.0"]