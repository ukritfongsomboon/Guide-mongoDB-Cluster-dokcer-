# MongoDB Cluster ด้วย Docker Compose

## ภาพรวม

ชุด Docker Compose นี้ใช้สำหรับสร้างระบบ MongoDB replica set ที่พร้อมใช้งาน โดยประกอบด้วย 3 instance และ Mongo Express สำหรับจัดการหน้าเว็บ พร้อมด้วยระบบการตรวจสอบและ Grafana Dashboard

**ข้อมูลการเข้าใช้:**
- ชื่อผู้ใช้: `admin`
- รหัสผ่าน: `qwerty1234567890`

---

## การติดตั้งเบื้องต้น

### สร้างไฟล์ mongodb.key

ไฟล์ `mongodb.key` ใช้สำหรับการรักษาความปลอดภัยในการสื่อสารระหว่าง MongoDB replica set members

**วิธีที่ 1: สร้างด้วย OpenSSL (แนะนำ)**

```bash
# สร้าง Key file
openssl rand -base64 756 > mongodb.key

# ตั้งค่าสิทธิ์ให้ปลอดภัย (owner read/write only)
chmod 400 mongodb.key

# ตรวจสอบว่าสร้างสำเร็จ
ls -la mongodb.key
```

**วิธีที่ 2: สร้างด้วย Python**

```bash
python3 -c "import secrets; print(secrets.token_hex(384))" > mongodb.key
chmod 400 mongodb.key
```

**วิธีที่ 3: สร้างด้วย OpenSSL (แบบ Linux/Mac)**

```bash
openssl rand -base64 756 | tr -d '\n' > mongodb.key
chmod 400 mongodb.key
```

### คุณสมบัติของ mongodb.key

- ไฟล์ควรมีขนาด 600-1024 bytes เมื่อ encode เป็น base64
- ใช้สำหรับ authentication ระหว่าง replica set members
- ไฟล์นี้จะอยู่ใน .gitignore เพื่อไม่ให้ถูก commit ไปยัง repository
- สามารถใช้ร่วมกับรหัสผ่านของผู้ใช้สำหรับความปลอดภัยเพิ่มเติม

### ข้อควรระวัง

⚠️ **สำคัญ:**
- ไฟล์ mongodb.key ต้องมีสิทธิ์ 400 (owner read only)
- ไฟล์นี้ต้องมีความเหมือนกันในทุก MongoDB instances
- อย่าแชร์ไฟล์นี้ในที่สาธารณะหรือ version control
- สำหรับ replica set ใหม่ จำเป็นต้องสร้างไฟล์ใหม่

---

## เริ่มต้นใช้งานอย่างรวดเร็ว

### 1. เริ่มต้นระบบทั้งหมด

```bash
bash start-cluster.sh
```

#### ลำดับขั้นตอนการเริ่มต้นอัตโนมัติ (5 Steps)

Script `start-cluster.sh` ทำงานตามลำดับขั้นตอนดังนี้:

**Step 0/4: เตรียมใช้ Data Directories**
- รัน `init-data-dirs.sh` เพื่อสร้างไดเรกทอรี่ที่จำเป็น
- สร้าง `./data/mongo1`, `./data/mongo2`, `./data/mongo3`, `./data/prometheus`, `./data/grafana`
- แก้ไขสิทธิ์ของไดเรกทอรี่ให้ถูกต้อง
- สร้าง `mongodb.key` ถ้ายังไม่มี

**Step 1/4: เริ่มต้น MongoDB Containers**
- เริ่มต้น mongo1, mongo2, mongo3 containers
- รอให้ containers สตาร์ท

**Step 2/4: รอให้ MongoDB instances เป็น Healthy**
- ตรวจสอบสถานะ healthcheck ของทั้ง 3 instances
- แสดง progress bar ในการรอ
- มีเวลา timeout สูงสุด 60 วินาที

**Step 3/4: เตรียมใช้ Replica Set**
- รัน `init-replica-set.sh` เพื่อ initialize replica set
- ตั้งค่า primary node (mongo1) และ secondary nodes (mongo2, mongo3)
- สำเร็จทั้งหมดก่อนจึงค่อยเริ่ม services ที่เหลือ

**Step 4/4: เริ่มต้น Services ที่เหลือ**
- เริ่มต้น Mongo Express
- เริ่มต้น MongoDB Exporter
- เริ่มต้น Prometheus
- เริ่มต้น Grafana
- รอให้บริการทั้งหมดพร้อมใช้งาน
- แสดง summary ของสถานะบริการและ access points

#### ประโยชน์ของลำดับขั้นตอนนี้

✅ **ความปลอดภัยที่ดี**: Replica set ได้รับ initialize อย่างถูกต้องก่อนที่ applications อื่นจะเชื่อมต่อ

✅ **ลดปัญหา**: ไม่มี race conditions หรือ connection errors

✅ **Visibility**: แสดง progress และ access points หลังจากเสร็จ

✅ **Error Handling**: หยุดกระบวนการถ้ามี error ในไหนก็ได้

### 2. หยุดระบบทั้งหมด

```bash
bash stop-cluster.sh
```

### 3. ตรวจสอบสถานะ

```bash
bash cluster-status.sh
```

### 4. รัน Tests

```bash
bash test-cluster.sh
```

---

## จุดเข้าถึงบริการ

| บริการ | URL | Port | ข้อมูลการเข้าใช้ |
|---------|-----|------|-------------|
| Mongo Express | http://localhost:8081 | 8081 | admin / qwerty1234567890 |
| Grafana | http://localhost:3000 | 3000 | admin / admin |
| Prometheus | http://localhost:9090 | 9090 | ไม่ต้องมี |
| MongoDB Exporter (Metrics) | http://localhost:9216/metrics | 9216 | ไม่ต้องมี |
| MongoDB (Replica Set) | mongodb://admin:qwerty1234567890@localhost:27017,localhost:27018,localhost:27019/?replicaSet=myReplicaSet&authSource=admin | 27017-27019 | admin / qwerty1234567890 |

### พอร์ต MongoDB แต่ละตัว
- mongo1: localhost:27017 (Primary)
- mongo2: localhost:27018 (Secondary)
- mongo3: localhost:27019 (Secondary)

---

## คำสั่งที่พร้อมใช้งาน

### เตรียมใช้ Data Directories (ครั้งแรก)
```bash
bash init-data-dirs.sh
```
- สร้างไดเรกทอรี่สำหรับเก็บข้อมูล
- แก้ไขสิทธิ์ของไดเรกทอรี่
- สร้าง `mongodb.key` อัตโนมัติ (ถ้ายังไม่มี)

**หมายเหตุ:** Script นี้จะถูกเรียกโดยอัตโนมัติโดย `start-cluster.sh` ก่อนเริ่มต้น cluster

### เริ่มต้น Cluster
```bash
bash start-cluster.sh
```
เริ่มต้นบริการทั้งหมด (รวม init-data-dirs.sh) และกำหนดค่า replica set

### หยุด Cluster
```bash
bash stop-cluster.sh
```
หยุด containers ทั้งหมด

### ตรวจสอบสถานะ Cluster
```bash
bash cluster-status.sh
```
แสดงสถานะปัจจุบันของ containers ทั้งหมดและสมาชิก replica set

### รัน Tests
```bash
bash test-cluster.sh
```
รัน tests ที่ครอบคลุม รวมถึง:
- ตรวจสอบสุขภาพของ containers
- ตรวจสอบการกำหนดค่า replica set
- ทดสอบการเก็บข้อมูล
- ตรวจสอบการอ่านจากทุกโหนด
- ตรวจสอบการเข้าถึง Mongo Express

### เตรียมใช้ Replica Set (ด้วยตนเอง)
```bash
bash init-replica-set.sh
```
เตรียมใช้ replica set ด้วยตนเอง (โดยปกติจะทำโดยอัตโนมัติโดย `start-cluster.sh`)

---

## การใช้ Docker Compose โดยตรง

### เริ่มต้นบริการ
```bash
docker-compose up -d
```

### หยุดบริการ
```bash
docker-compose down
```

### ดูบันทึก
```bash
docker-compose logs -f
```

### ดูบันทึกบริการเฉพาะ
```bash
docker-compose logs -f mongo1
docker-compose logs -f mongo-express
```

### ดู containers ทั้งหมด
```bash
docker-compose ps
```

### รันคำสั่งใน container
```bash
docker exec -it mongo1 mongosh --authenticationDatabase=admin -u admin -p qwerty1234567890
```

### ลบข้อมูลทั้งหมด
```bash
docker-compose down -v
```

---

## เชื่อมต่อจากแอปพลิเคชั่น

### Node.js (MongoDB Driver)
```javascript
const { MongoClient } = require('mongodb');

const client = new MongoClient('mongodb://admin:qwerty1234567890@localhost:27017,localhost:27018,localhost:27019/?replicaSet=myReplicaSet&authSource=admin');
```

### Python (PyMongo)
```python
from pymongo import MongoClient

client = MongoClient('mongodb://admin:qwerty1234567890@localhost:27017,localhost:27018,localhost:27019/?replicaSet=myReplicaSet&authSource=admin')
```

### MongoDB Compass (GUI Client)
1. เปิด MongoDB Compass
2. คลิก "New Connection"
3. วาง connection string:
   ```
   mongodb://admin:qwerty1234567890@localhost:27017,localhost:27018,localhost:27019/?replicaSet=myReplicaSet&authSource=admin
   ```
4. คลิก "Connect"

---

## รายละเอียดบริการ

### MongoDB Instances
- **mongo1**: Port 27017 (Primary)
- **mongo2**: Port 27018 (Secondary)
- **mongo3**: Port 27019 (Secondary)

ทุก instance:
- ใช้ MongoDB เวอร์ชัน 5
- มีการกำหนดค่า authentication
- เป็นส่วนหนึ่งของ replica set: `myReplicaSet`
- ใช้ persistent volumes สำหรับข้อมูล

### Mongo Express
- **Port**: 8081
- **URL**: http://localhost:8081
- **คุณสมบัติ**: การจัดการฐานข้อมูล, การจัดการผู้ใช้, การแสดงข้อมูล

---

## กำหนดค่า Replica Set

Replica set ถูกกำหนดค่าด้วยสมาชิก 3 ตัว:
```
_id: "myReplicaSet"
members:
  - _id: 0, host: "mongo1:27017" (Primary)
  - _id: 1, host: "mongo2:27017" (Secondary)
  - _id: 2, host: "mongo3:27017" (Secondary)
```

---

## การเก็บบันทึกข้อมูล

ข้อมูลถูกเก็บไว้ใน Docker volumes:
- `mongo1_data`: ข้อมูลสำหรับ mongo1
- `mongo2_data`: ข้อมูลสำหรับ mongo2
- `mongo3_data`: ข้อมูลสำหรับ mongo3

Volumes เหล่านี้จะยังคงอยู่แม้เมื่อ containers ถูกหยุด

**เพื่อลบข้อมูลทั้งหมด:**
```bash
docker-compose down -v
```

---

## การแก้ไขปัญหา

### Containers ไม่เริ่มต้น
```bash
docker-compose logs
```

### Replica set ไม่ได้ถูกเตรียมใช้
```bash
bash init-replica-set.sh
```

### ตรวจสอบสุขภาพของ container เฉพาะ
```bash
docker exec mongo1 mongosh --eval "rs.status()" --authenticationDatabase=admin -u admin -p qwerty1234567890
```

### รีเซ็ตทุกอย่าง
```bash
docker-compose down -v
bash start-cluster.sh
```

### ปัญหาการเชื่อมต่อ
- ตรวจสอบให้แน่ใจว่าพอร์ต 27017, 27018, 27019 และ 8081 ไม่ได้ถูกใช้งาน
- ตรวจสอบว่า Docker daemon ทำงานอยู่
- ตรวจสอบการเชื่อมต่อเครือข่าย

---

## การดำเนินการทั่วไป

### แสดงรายการฐานข้อมูลทั้งหมด
```bash
docker exec -it mongo1 mongosh --authenticationDatabase=admin -u admin -p qwerty1234567890 --eval "db.adminCommand('listDatabases')"
```

### สร้างฐานข้อมูลใหม่
```bash
docker exec -it mongo1 mongosh --authenticationDatabase=admin -u admin -p qwerty1234567890 --eval "db.getSiblingDB('mydb').createCollection('mycol')"
```

### แทรกข้อมูลตัวอย่าง
```bash
docker exec -it mongo1 mongosh --authenticationDatabase=admin -u admin -p qwerty1234567890 --eval "
db.getSiblingDB('mydb').mycol.insertOne({
  name: 'John Doe',
  email: 'john@example.com',
  createdAt: new Date()
})
"
```

### ทดสอบการล้มเหลว (Failover)
```bash
docker stop mongo1
bash cluster-status.sh
docker start mongo1
```

---

## ทดสอบ Cluster

รัน test suite ที่รวมอยู่:
```bash
bash test-cluster.sh
```

สิ่งนี้จะตรวจสอบ:
- ทุก containers ทำงานอยู่
- Replica set ได้รับการกำหนดค่าอย่างถูกต้อง
- สามารถเขียนและอ่านข้อมูลได้
- Mongo Express สามารถเข้าถึงได้
- Connection strings ทำงานอย่างถูกต้อง

---

## การตรวจสอบและ Prometheus

### ภาพรวม

Cluster รวมถึง:
1. **mongodb_exporter** - เปิดเผย MongoDB metrics ในรูปแบบ Prometheus
2. **Prometheus** - ฐานข้อมูลอนุกรมเวลาที่ดึง (scrapes) และเก็บค่า metrics

### การเข้าถึง Prometheus

**Dashboard:**
```
http://localhost:9090
```

**ไฟล์กำหนดค่า:**
```
./prometheus.yml
```

**การเก็บข้อมูล:**
```
prometheus_data/ (Docker volume)
```

### Metrics ที่พร้อมใช้

**MongoDB Exporter (Port 9216):**
```
http://localhost:9216/metrics
```

**MongoDB Metrics ทั่วไป:**
- `mongodb_connections` - การเชื่อมต่อปัจจุบันและพร้อมใช้
- `mongodb_asserts_total` - Assert counters
- `mongodb_uptime_seconds` - เวลาทำงานของฐานข้อมูล
- `mongodb_memory_virtual_mb` - การใช้หน่วยความจำเสมือน
- `mongodb_memory_resident_mb` - การใช้หน่วยความจำ Resident
- `mongodb_opcounters_total` - Operation counters (insert, query, update, delete)
- `mongodb_repl_*` - Replica set metrics

### กำหนดค่า Prometheus

ไฟล์ `prometheus.yml` ถูกกำหนดค่าเพื่อ scrape metrics จาก `mongodb_exporter`:

```yaml
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  - job_name: 'mongodb-exporter'
    static_configs:
      - targets: ['mongodb_exporter:9216']
    scrape_interval: 10s
```

### การสอบถาม Metrics

**ผ่าน Prometheus UI:**
1. นำทางไปยัง http://localhost:9090
2. คลิกแท็บ "Graph"
3. ป้อนชื่อ metric (เช่น `mongodb_connections`)
4. คลิก "Execute"

**ผ่าน API:**
```bash
# สอบถาม connections metric
curl 'http://localhost:9090/api/v1/query?query=mongodb_connections'

# สอบถามในช่วงเวลา
curl 'http://localhost:9090/api/v1/query_range?query=mongodb_connections&start=1704067200&end=1704153600&step=300'

# แสดงรายการ metrics ที่พร้อมใช้
curl 'http://localhost:9090/api/v1/label/__name__/values'
```

### ตรวจสอบ Metrics

```bash
# ดู metrics ทั้งหมดที่พร้อมใช้
curl http://localhost:9216/metrics

# ดู metric เฉพาะจาก exporter
curl http://localhost:9216/metrics | grep mongodb_connections

# ตรวจสอบ Prometheus targets
curl http://localhost:9090/api/v1/targets | jq '.data.activeTargets[].scrapeUrl'

# สอบถาม Prometheus สำหรับ metric เฉพาะ
curl 'http://localhost:9090/api/v1/query?query=mongodb_connections'
```

---

## Grafana Dashboard

### ภาพรวม

Grafana ได้รับการรวมเข้าด้วยตัวแล้ว ทำให้พร้อมใช้งาน!

**เข้าถึง Grafana:**
```
URL: http://localhost:3000
Username: admin
Password: admin
```

### คุณสมบัติที่รวมอยู่

1. **Prometheus Data Source** (กำหนดค่าแล้ว)
   - เชื่อมต่ออยู่กับ Prometheus โดยอัตโนมัติ
   - ไม่ต้องการการตั้งค่าเพิ่มเติม

2. **MongoDB Cluster Monitoring Dashboard** (สร้างแล้ว)
   - การเชื่อมต่อปัจจุบัน
   - เวลาทำงาน MongoDB
   - การใช้หน่วยความจำ
   - Asserts

**ตำแหน่ง Dashboard:**
- ไฟล์: `grafana/provisioning/dashboards/mongodb-cluster.json`
- ดู: http://localhost:3000/d/mongodb-cluster

### ตัวอย่าง Grafana Dashboard ที่นิยม

Grafana Community Dashboard สำหรับ MongoDB:
- **Dashboard ID 12079**: MongoDB Community Server
  - URL: https://grafana.com/grafana/dashboards/12079-mongodb/
  - รวม 20+ metrics สำหรับการตรวจสอบ MongoDB
  - รูปแบบการแสดงผลหลากหลายเพื่อติดตาม performance

### ปรับแต่ง Dashboards

**แก้ไข Existing Dashboard:**
1. นำทางไปยัง http://localhost:3000
2. คลิกที่ MongoDB Cluster Monitoring
3. คลิก "Edit" เพื่อแก้ไข panels

**สร้าง New Dashboard:**
1. คลิก "+" → "Dashboard"
2. เพิ่ม panels ด้วย PromQL queries
3. ตัวอย่าง queries:
   - `mongodb_connections{state="current"}` - การเชื่อมต่อปัจจุบัน
   - `mongodb_instance_uptime_seconds` - เวลาทำงาน
   - `rate(mongodb_opcounters_total[5m])` - Operation rate

**เพิ่ม Panels เพิ่มเติม:**
1. คลิก "Add panel"
2. เลือก Prometheus data source
3. ป้อน PromQL query
4. ปรับแต่ง visualization (graph, gauge, stat, เป็นต้น)

### MongoDB Metrics ที่นิยมสำหรับ Dashboards

```
mongodb_connections{state="current"}           # การเชื่อมต่อปัจจุบัน
mongodb_connections{state="available"}         # การเชื่อมต่อที่พร้อมใช้
mongodb_instance_uptime_seconds               # เวลาทำงานของฐานข้อมูล
mongodb_memory{type="resident"}               # Resident memory
rate(mongodb_opcounters_total[5m])            # Operations ต่อวินาที
mongodb_asserts_total                         # Total asserts
mongodb_extra_info_page_faults_total          # Page faults
```

### เปลี่ยนรหัสผ่าน Admin

```bash
# เปลี่ยนรหัสผ่านผ่าน UI:
# 1. คลิกไอคอนโปรไฟล์ (มุมบนขวา)
# 2. เลือก "Preferences"
# 3. เลื่อนไปยัง "Change password"

# หรือผ่าน API:
curl -X PUT http://localhost:3000/api/user/password \
  -H "Content-Type: application/json" \
  -u "admin:admin" \
  -d '{"oldPassword":"admin","newPassword":"newpassword"}'
```

### การเตรียมใช้ Grafana

ไฟล์กำหนดค่าจะโหลดอัตโนมัติจาก:
- Datasources: `grafana/provisioning/datasources/prometheus.yml`
- Dashboards: `grafana/provisioning/dashboards/dashboard.yml`

เพื่อเพิ่ม dashboards ใหม่:
1. บันทึกไฟล์ JSON dashboard ไปยัง `grafana/provisioning/dashboards/`
2. Grafana จะโหลดอัตโนมัติเมื่อเริ่มต้นใหม่

### Retention Policy

Prometheus เก็บข้อมูลเป็นเวลา **15 วัน** โดยค่าเริ่มต้น เพื่อแก้ไข:

แก้ไข `docker-compose.yml` และเปลี่ยน Prometheus command:
```yaml
command:
  - "--retention.time=30d"
```

จากนั้นเริ่มต้นใหม่:
```bash
docker-compose up -d prometheus
```

---

## ภาพรวมไฟล์

| ไฟล์ | วัตถุประสงค์ |
|------|---------|
| `docker-compose.yml` | การกำหนดค่า Docker Compose หลัก (ใช้ bind mounts ใน ./data) |
| `start-cluster.sh` | เริ่มต้น cluster โดยอัตโนมัติ (เรียก init-data-dirs.sh ก่อน) |
| `init-data-dirs.sh` | สร้างและเตรียมใช้ data directories และ mongodb.key |
| `stop-cluster.sh` | หยุด containers ทั้งหมด |
| `cluster-status.sh` | ตรวจสอบสถานะ cluster |
| `test-cluster.sh` | รัน tests ที่ครอบคลุม |
| `init-replica-set.sh` | เตรียมใช้ replica set ด้วยตนเอง |
| `SETUP_GUIDE.md` | คู่มือการตั้งค่าและการใช้งานโดยละเอียด |
| `QUICK_REFERENCE.md` | การอ้างอิงอย่างรวดเร็ว |
| `README.md` | ไฟล์นี้ - คู่มือครอบคลุม |

---

## เครือข่าย (Network)

บริการทั้งหมดสื่อสารผ่านเครือข่าย Docker bridge ที่ชื่อว่า `mongoCluster`

---

## พิจารณาด้านประสิทธิภาพ

- สำหรับการใช้งาน production ให้พิจารณา:
  - ใช้ named volumes หรือ bind mounts เพื่อประสิทธิภาพที่ดีขึ้น
  - เพิ่มข้อ จำกัด memory และ resource constraints
  - เปิดใช้ write concern และ read preferences
  - ตั้งค่าการตรวจสอบและการบันทึก
  - ใช้ MongoDB versions ที่แตกต่างหากจำเป็น

---

## แหล่งข้อมูลเพิ่มเติม

- MongoDB Documentation: https://docs.mongodb.com/
- Docker Documentation: https://docs.docker.com/
- Mongo Express Documentation: https://github.com/mongo-express/mongo-express
- MongoDB Exporter: https://github.com/percona/mongodb_exporter
- Prometheus Documentation: https://prometheus.io/docs/
- Grafana Documentation: https://grafana.com/docs/
- Grafana MongoDB Dashboard: https://grafana.com/grafana/dashboards/12079-mongodb/

---

## การสนับสนุน

สำหรับปัญหาหรือคำถาม:
1. ตรวจสอบ Docker logs: `docker-compose logs`
2. รัน test suite: `bash test-cluster.sh`
3. ตรวจสอบ MongoDB status: `bash cluster-status.sh`
