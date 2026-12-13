const express = require("express");
const locationRoutes = require("./routes/location.routes");
const dynamicRoutes = require("./routes/dynamic.routes");

const app = express();
app.use(express.json());

app.use("/api", locationRoutes);
app.use("/api/db", dynamicRoutes);

const PORT = 3000;
app.listen(PORT, () => {
  console.log(`Server is running on http://localhost:${PORT}`);
});
