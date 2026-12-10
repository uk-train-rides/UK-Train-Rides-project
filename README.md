<img src="docs/images/thomas.png" align="center">
<p align="center">
  <img src="https://img.shields.io/badge/built%20with-pandas-1E70B8?style=flat&labelColor=555" alt="pandas">
  <img src="https://img.shields.io/badge/built%20with-matplotlib-D1202F?style=flat&labelColor=555" alt="matplotlib">
  <img src="https://img.shields.io/badge/python-3.14-2F9E44?style=flat&labelColor=555" alt="python">
  <img src="https://img.shields.io/badge/jupyter-notebook-8B5A2B?style=flat&labelColor=555" alt="jupyter">
</p>


# DEPI Graduation Project

[View the Tableau Dashboard](https://public.tableau.com/views/RailwayData_17950456517470/Dashboard3)

This graduation project is part of the DEPI Professional Data Analysis Track. Each team member is responsible for a specific technology or tool used throughout the project.

<div>
  <table>
    <tr>
      <th align="center">Name</th>
      <th align="center">Segment</th>
    </tr>
    <tr>
      <td align="center">Aly</td>
      <td align="center">Python 🐍</td>
    </tr>
    <tr>
      <td align="center">Mahitab</td>
      <td align="center">SQL 🗄️</td>
    </tr>
    <tr>
      <td align="center">Peter</td>
      <td align="center">Looker 📊</td>
    </tr>
    <tr>
      <td align="center">Sama</td>
      <td align="center">Tableau 📈</td>
    </tr>
    <tr>
      <td align="center">Shahd</td>
      <td align="center">Power BI 💡</td>
    </tr>
  </table>
</div>

## Star Schema

![Star schema](docs/images/star_schema.png)

## Project Structure

```
UK-Train-Rides-project/
├── data/
│   ├── cleaned/
│   ├── raw/
│   │   └── railway.csv
│   └── star/
│       ├── dim_journey.csv
│       ├── dim_railcard.csv
│       ├── dim_routes.csv
│       ├── dim_sale_details.csv
│       └── fact_ticket.csv
├── docs/
│   ├── diagrams/
│   │   └── star_schema.drawio
│   ├── images/
│   │   ├── analysis.gif
│   │   ├── star_schema.png
│   │   └── thomas.png
│   ├── Normalization & Star Schema.docx
│   └── Project Planning.docx
├── notebooks/
│   └── main.ipynb
├── src/
│   ├── __init__.py
│   └── plotting.py
├── SQL/
|   ├── Star Schem.png
|   ├── Star Schema.drawio
|   └── UK_TrainRides.sql
├── .gitignore
├── README.md
└── requirements.txt
```
