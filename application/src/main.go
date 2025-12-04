package main

import (
	"net/http"
	"os"
	controller "github.com/wiz-security-lab/todo-app/controllers"
	"github.com/gin-gonic/gin"
	"github.com/joho/godotenv"
)

func index(c *gin.Context) {
	c.HTML(http.StatusOK, "login.html", nil)
}

// Health check endpoint
func health(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"status": "healthy",
		"service": "security-lab-app",
	})
}

// Security Dashboard
func dashboard(c *gin.Context) {
	c.HTML(http.StatusOK, "dashboard.html", nil)
}

// Exercise file endpoint (verification)
func wizexercise(c *gin.Context) {
	content, err := os.ReadFile("/app/wizexercise.txt")
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{
			"error": "wizexercise.txt not found",
			"message": err.Error(),
		})
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"file": "wizexercise.txt",
		"content": string(content),
		"path": "/app/wizexercise.txt",
		"exists": true,
	})
}

func main() {
	godotenv.Overload()
	
	router := gin.Default()
	router.LoadHTMLGlob("assets/*.html")
	router.Static("/assets", "./assets")

	// Health and utility endpoints
	router.GET("/health", health)
	router.GET("/wizexercise", wizexercise)
	router.GET("/dashboard", dashboard)
	router.GET("/security", dashboard)

	// Application routes
	router.GET("/", index)
	router.GET("/todos/:userid", controller.GetTodos)
	router.GET("/todo/:id", controller.GetTodo)
	router.POST("/todo/:userid", controller.AddTodo)
	router.DELETE("/todo/:userid/:id", controller.DeleteTodo)
	router.DELETE("/todos/:userid", controller.ClearAll)
	router.PUT("/todo", controller.UpdateTodo)

	// Auth routes
	router.POST("/signup", controller.SignUp)
	router.POST("/login", controller.Login)
	router.GET("/todo", controller.Todo)

	router.Run(":8080")
}

