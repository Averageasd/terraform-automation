const express = require("express");
const cors = require("cors");

const app = express();

app.use(cors());
app.use(express.json());

app.get("/api/test", (req, res) => {
  res.json({ status: "OK test", time: new Date() });
});

app.get("/api/hello", (req, res) => {
  res.json({ message: "Hello from EC2 backend" });
});

app.get("/api/test2", (req, res) => {
  res.json({ message: "Hello from EC2 backend" });
});

app.get("/api/test3", (req, res) => {
  res.json({ message: "Hello from EC2 backend" });
});


const PORT = 3000;

app.listen(PORT,  "0.0.0.0",() => {
  console.log(`Backend running on port ${PORT}`);
});