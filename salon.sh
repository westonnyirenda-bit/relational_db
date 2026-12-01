#!/bin/bash

set -e

echo "~~~~~ SALON SERVICES ~~~~~"
echo
echo "Welcome to My Salon, how can I help you?"
echo

print_services() {
  psql -U postgres -d salon -t -A -v ON_ERROR_STOP=1 \
    -c "SELECT service_id || ') ' || name FROM services ORDER BY service_id;"
}

print_services

while true; do
  read SERVICE_ID_SELECTED
  SERVICE_NAME=$(psql -U postgres -d salon -t -A -v ON_ERROR_STOP=1 \
    -v service_id="$SERVICE_ID_SELECTED" -f - <<'SQL'
SELECT name FROM services WHERE service_id::text = :'service_id';
SQL
  )

  if [ -n "$SERVICE_NAME" ]; then
    break
  fi

  echo
  echo "I could not find that service. What would you like today?"
  print_services
done

echo
echo "What's your phone number?"
read CUSTOMER_PHONE

CUSTOMER_NAME=$(psql -U postgres -d salon -t -A -v ON_ERROR_STOP=1 \
  -v phone="$CUSTOMER_PHONE" -f - <<'SQL'
SELECT name FROM customers WHERE phone = :'phone';
SQL
)

if [ -z "$CUSTOMER_NAME" ]; then
  echo
  echo "I don't have a record for that phone number, what's your name?"
  read CUSTOMER_NAME
  psql -U postgres -d salon -v ON_ERROR_STOP=1 \
    -v name="$CUSTOMER_NAME" \
    -v phone="$CUSTOMER_PHONE" -f - <<'SQL'
INSERT INTO customers (name, phone) VALUES (:'name', :'phone');
SQL
fi

echo
echo "What time would you like your $SERVICE_NAME, $CUSTOMER_NAME?"
read SERVICE_TIME

psql -U postgres -d salon -v ON_ERROR_STOP=1 \
  -v service_id="$SERVICE_ID_SELECTED" \
  -v phone="$CUSTOMER_PHONE" \
  -v service_time="$SERVICE_TIME" -f - <<'SQL'
INSERT INTO appointments (customer_id, service_id, time)
VALUES (
  (SELECT customer_id FROM customers WHERE phone = :'phone'),
  :'service_id',
  :'service_time'
);
SQL

echo
echo "I have put you down for a $SERVICE_NAME at $SERVICE_TIME, $CUSTOMER_NAME."
